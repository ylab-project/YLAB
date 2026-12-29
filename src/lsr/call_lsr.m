function [x, fval, exitflag, com, secdim] = call_lsr(com, options)
%call_lsr - 局所探索の試行とフェーズを実行し最良解を選ぶ
%
%   [x, fval, exitflag, com, secdim] = call_lsr(com, options) は、
%   通常は試行履歴の最良解を、0反復では開始時の断面を返す。
%
%   入力引数:
%     com     - モデルと断面リストの共通データ
%     options - 探索条件と履歴保存・再開条件
%
%   出力引数:
%     x        - 選択した設計変数 [nvar×1]
%     fval     - 選択した解の目的関数値
%     exitflag - 探索の終了状態
%     com      - 共通データ（探索時は制約分類と制約数を含む）
%     secdim   - 初期断面またはLSFRの許容解の評価断面（記録なしは空）

% --- common ---
secmgr = com.secmgr;
phase = get_optimization_phases(com, options);
max_idphase = phase(end);
first_lsfr = get_first_lsfr_phase(options.algorithm);

% 診断ロガーを今回実行の設定へ初期化する（診断ファイル未指定なら無効）
init_logger(options.lsfr_diagnostic_file);

% 上下限値
lb = secmgr.lb;
ub = secmgr.ub;
isvar = com.design.variable.isvar;
lb(~isvar) = com.design.variable.value(~isvar);
ub(~isvar) = com.design.variable.value(~isvar);

% 履歴準備
trials = [];
trials_history = [];
xopt = [];

% 履歴読み込み
if ~isempty(options.matfile)
  resume = load(options.matfile);
  validate_resume_variables();
  if any(secmgr.idsec2stype == PRM.BRB)
    validate_brb_history(resume);
  end
  resume.history = ensure_lsr_history_info(resume.history);
  % 以前の履歴には、採用しなかった許容解の記録がない。LSFRを含む
  % 探索では、新しいフェーズの履歴と同じ項目にそろえる。
  if isfinite(first_lsfr) && ~isfield(resume.history, 'best_feasible')
    resume.history(1).best_feasible = struct([]);
  end
end

% 保存先の履歴ファイルに既存の履歴がある場合は、探索の前に
% 探索変数の形式を確認する。
if options.maxiter > 0 && any(secmgr.idsec2stype == PRM.BRB) ...
    && isfile(options.historyfile)
  names = who('-file', options.historyfile);
  if any(ismember(names, {'history', 'x0', 'xopt'}))
    marker = struct;
    if ismember('brb_format', names)
      marker = load(options.historyfile, 'brb_format');
    end
    validate_brb_history(marker);
  end
end

% 初期解生成の部材情報と部材長を同じ上限断面から取得する。
options.idphase = max_idphase;
secdim_ub = secmgr.findNearestSection(ub, options);
% 各フェーズには準備計算の分割を渡し、LSRでは候補ごとに再判定する。
com = update_frame_data(secdim_ub, com, options, isfinite(first_lsfr));
lm = calc_member_length_from_node(com.node, ...
  [com.member.property.idnode1 com.member.property.idnode2]);

if options.maxiter > 0
  % 探索で使う初期ペナルティ係数と上限断面の制約違反を求める。
  secdim_lb = secmgr.findNearestSection(lb, options);
  flb = objective_lsr(secdim_lb, secmgr, com.steel_cost, com.section);
  fub = objective_lsr(secdim_ub, secmgr, com.steel_cost, com.section);
  f0 = (fub+flb)/2;
  x = write_back_xvar(secdim_ub, com, options);
  [cvec, result] = analysis_constraint(x, secdim_ub, com, options);
  check_max_section_violation(cvec, result, com, options);
  com.ncon = result.ncon;
  com.conlabel = result.conlabel;
end

% 初期解
if ~isempty(options.x0)
  x0 = options.x0;
end

% --- Local Search ---
iter_set = options.iter_set;
if isfinite(options.idtrial_resume)
  iter_set = iter_set(iter_set>=options.idtrial_resume);
end
if isempty(iter_set)
  error('call_lsr:EmptyIterSet', ...
    'No trial remains after applying idtrial_resume.');
end
% 反復上限は各フェーズ、時間上限はLSFRの1試行に適用する。
trial_exitflag = nan(1, max(options.iter_set));
if strcmp(options.algorithm, 'LSFR') && exist('resume', 'var') ...
    && isfield(resume, 'trial_exitflag')
  % やり直す試行以降には、前回の停止理由を持ち込まない。
  n = min(iter_set(1) - 1, numel(resume.trial_exitflag));
  trial_exitflag(1:n) = resume.trial_exitflag(1:n);
end
for idtrial = iter_set
  options.idtrial = idtrial;
  rng(idtrial);
  % 同一試行のLSFRフェーズ間で開始時のRC梁種別を引き継ぐ。
  initial = [];

  % 履歴ファイル読み込み
  if (options.idtrial_resume == idtrial && exist('resume','var'))
    [x0, history] = load_trial;
    start_idphase = options.idphase_resume;
    if isfield(history.initial, 'rank_rc_girder')
      initial = history.initial;
    elseif start_idphase > first_lsfr
      initial = resume.history(idtrial, first_lsfr).initial;
    end
    if strcmp(options.algorithm, 'LSFR') && isempty(history.iter)
      % 初期評価だけで時間切れになった履歴は、初期点から始める。
      history = [];
    end
  else
    % ランダム初期解生成
    if idtrial>1 || isempty(options.x0)
      x0 = secmgr.generateRandomXvar(idtrial, com.member, lm, options);
    end
    history = [];
    start_idphase = 1;
  end
  trial_timer = tic;
  for idphase = phase(start_idphase:end)
    options = set_optimization_phase(com, options, idphase);
    % 再開で読み込んだ履歴は再開した試行の開始フェーズだけで使い、
    % 以降のフェーズは前のフェーズの採用値から新しく探索する。
    if idphase ~= start_idphase
      x0 = xopt;
      history = [];
    end
    x0(~isvar) = com.design.variable.value(~isvar);
    if options.maxiter == 0
      % 最初の試行・開始フェーズで選んだ断面をそのまま出力に渡す。
      secdim = secmgr.findNearestSection(x0, options);
      x = write_back_xvar(secdim, com, options);
      x = x(:);
      fval = objective_lsr(secdim, secmgr, com.steel_cost, com.section);
      exitflag = 0;
      return
    end
    options.mu = f0*options.mu0(options.idphase);
    [xopt, fval, exitflag, history] = lsr(x0, com, history, options, ...
      initial, trial_timer);
    if isfield(history.initial, 'rank_rc_girder')
      initial = history.initial;
    end
    save_trial
    % 最終フェーズの収束や反復上限は、保存中に時間を超えても保つ。
    if strcmp(options.algorithm, 'LSFR') && idphase < max_idphase ...
        && ~isempty(options.maxtime) && toc(trial_timer) >= options.maxtime
      exitflag = PRM.EXITFLAG_TIMEOUT;
    end
    if exitflag == PRM.EXITFLAG_TIMEOUT
      fprintf('試行%dが時間上限%g秒に達しました。\n', ...
        idtrial, options.maxtime);
      break
    end
  end
  if strcmp(options.algorithm, 'LSFR')
    trial_exitflag(idtrial) = exitflag;
    trials.trial_exitflag = trial_exitflag;
  end
end

% 最良解の選択
best = select_best_lsr_history(trials.history, options.iter_set, ...
  max_idphase);
x = best.xvar(:);
fval = best.fval;
secdim = best.secdim;

% 許容解が見つからなかった場合
if best.maxvio > PRM.TOL_MAX_VIOLATION
  exitflag = PRM.EXITFLAG_NO_FEASIBLE;
elseif strcmp(options.algorithm, 'LSFR')
  exitflag = trial_exitflag(best.idtrial);
  if isnan(exitflag)
    % 既存の再開履歴には完了試行の終了理由が記録されていない。
    exitflag = PRM.EXITFLAG_MAXITER;
  end
end

return
%--------------------------------------------------------------------------
  function save_trial
  %save_trial - 現在の試行・フェーズの結果を履歴ファイルへ保存する
  %
  %   save_trial は、外側の探索結果をtrialsとtrials_historyへ反映する。
  %   履歴ファイルの指定がない場合は保存しない。
  %
  %   入力引数:
  %     なし（外側の探索状態を参照）
  %
  %   出力引数:
  %     なし（外側のtrialsとtrials_historyを更新）

    if isempty(options.historyfile)
      return
    end
    if isempty(trials)
      trial_filename = options.historyfile;
      trials = matfile(trial_filename, 'Writable', true);
      if any(secmgr.idsec2stype == PRM.BRB)
        trials.brb_format = PRM.BRB_SOLUTION_FORMAT;
      end
    end
    n1 = max(options.iter_set);
    n2 = max_idphase;
    nx = size(xopt, 2);
    if isempty(trials_history)
      initialize_trials_history(n1, n2)
    end
    if (strcmp(options.algorithm, 'LSFR') && idtrial == iter_set(1) ...
        && idphase == start_idphase) || needs_trial_initialization( ...
        nx, n1, n2)
      initialize_trials(nx, n1, n2)
    end
    n_ = length(history.iter);
    if n2==1
      trials.x0(:, idtrial) = x0(:);
      trials.xopt(:, idtrial) = xopt(:);
    else
      trials.x0(:, idtrial, idphase) = x0(:);
      trials.xopt(:, idtrial, idphase) = xopt(:);
    end
    trials.fval(idtrial, idphase) = fval;
    if n_ == 0
      trials.iter(idtrial, idphase) = 0;
      trials.time(idtrial, idphase) = history.initial.time;
      trials.nexec(idtrial, idphase) = history.initial.nexec;
    else
      trials.iter(idtrial, idphase) = history.iter(n_);
      trials.time(idtrial, idphase) = history.time(n_);
      trials.nexec(idtrial, idphase) = history.nexec(n_);
    end
    trials.maxvio(idtrial, idphase) = history.maxvio;
    trials_history(idtrial, idphase) = history;
    trials.history = trials_history;

    return
  end
%--------------------------------------------------------------------------
  function initialize_trials(nx, n1, n2)
  %initialize_trials - 試行履歴の数値配列を確保する
  %
  %   initialize_trials(nx, n1, n2) は、試行数とフェーズ数に合わせて
  %   配列を確保し、再開時は既存の記録をコピーする。
  %
  %   入力引数:
  %     nx - 設計変数の数
  %     n1 - 試行数
  %     n2 - フェーズ数
  %
  %   出力引数:
  %     なし（外側のtrialsを更新）

    x0_array = nan(nx, n1, n2);
    xopt_array = nan(nx, n1, n2);
    fval_array = nan(n1, n2);
    iter_array = nan(n1, n2);
    time_array = nan(n1, n2);
    maxvio_array = nan(n1, n2);
    nexec_array = nan(n1, n2);
    if exist('resume', 'var')
      x0_array = copy_array(x0_array, resume.x0, 2);
      xopt_array = copy_array(xopt_array, resume.xopt, 2);
      fval_array = copy_array(fval_array, resume.fval, 1);
      iter_array = copy_array(iter_array, resume.iter, 1);
      time_array = copy_array(time_array, resume.time, 1);
      maxvio_array = copy_array(maxvio_array, resume.maxvio, 1);
      nexec_array = copy_array(nexec_array, resume.nexec, 1);
    end
    if n2 == 1
      trials.x0 = x0_array(:,:,1);
      trials.xopt = xopt_array(:,:,1);
    else
      trials.x0 = x0_array;
      trials.xopt = xopt_array;
    end
    trials.fval = fval_array;
    trials.iter = iter_array;
    trials.time = time_array;
    trials.maxvio = maxvio_array;
    trials.nexec = nexec_array;
    if strcmp(options.algorithm, 'LSFR')
      % 再開した試行の途中で中断しても、前の試行の停止理由を残す。
      trials.trial_exitflag = trial_exitflag;
    end

    return
  end
%--------------------------------------------------------------------------
  function initialize_trials_history(n1, n2)
  %initialize_trials_history - 試行ごとの探索履歴配列を確保する
  %
  %   initialize_trials_history(n1, n2) は、指定サイズの履歴配列を
  %   確保し、再開時は保存済みの履歴を引き継ぐ。
  %
  %   入力引数:
  %     n1 - 試行数
  %     n2 - フェーズ数
  %
  %   出力引数:
  %     なし（外側のtrials_historyを更新）

    % 未実行のフェーズに他のフェーズの評価点を複製しない。
    names = fieldnames(history);
    blank = cell2struct(cell(size(names)), names, 1);
    trials_history = repmat(blank, n1, n2);
    if exist('resume', 'var')
      previous = orderfields(resume.history, history);
      trials_history = copy_array(trials_history, previous, 1);
    end

    return
  end
%--------------------------------------------------------------------------
  function validate_resume_variables
  %validate_resume_variables - 再開用データに必須変数があるか確認する
  %
  %   validate_resume_variables は、保存履歴の変数名を確認し、
  %   必須変数が不足する場合はエラーにする。
  %
  %   入力引数:
  %     なし（外側のresumeを参照）
  %
  %   出力引数:
  %     なし

    names = {'x0','xopt','fval','iter','time','maxvio','nexec','history'};
    for i = 1:numel(names)
      if ~isfield(resume, names{i})
        error('call_lsr:InvalidResumeFile', ...
          'Resume file does not contain %s.', names{i});
      end
    end

    return
  end
%--------------------------------------------------------------------------
  function array = copy_array(array, source, dim)
  %copy_array - 旧履歴配列の共通範囲を新しい配列へコピーする
  %
  %   array = copy_array(array, source, dim) は、各次元の共通範囲を
  %   コピーし、未実行の試行とフェーズは初期値に保つ。
  %
  %   入力引数:
  %     array  - コピー先の配列
  %     source - 保存済みの配列
  %     dim - 試行を表す次元。設計変数では2、その他は1
  %
  %   出力引数:
  %     array - 共通範囲を反映した配列

    subs = cell(1, dim + 1);
    for i = 1:numel(subs)
      subs{i} = 1:min(size(array, i), size(source, i));
    end
    if strcmp(options.algorithm, 'LSFR')
      % 時間切れで未実行のフェーズに前回の結果を残さない。
      subs{dim} = subs{dim}(subs{dim} < idtrial);
      array(subs{:}) = source(subs{:});
      subs{dim} = idtrial;
      subs{dim+1} = subs{dim+1}(subs{dim+1} < start_idphase);
    end
    array(subs{:}) = source(subs{:});

    return
  end
%--------------------------------------------------------------------------
  function tf = needs_trial_initialization(nx, n1, n2)
  %needs_trial_initialization - 履歴の変数とサイズを確認する
  %
  %   tf = needs_trial_initialization(nx, n1, n2) は、履歴配列の
  %   変数不足またはサイズの不一致があればtrueを返す。
  %
  %   入力引数:
  %     nx - 設計変数の数
  %     n1 - 試行数
  %     n2 - フェーズ数
  %
  %   出力引数:
  %     tf - 配列の初期化が必要か

    vars = who(trials);
    if isempty(vars)
      tf = true;
      return
    end
    vector_size = [nx n1];
    if n2>1
      vector_size = [nx n1 n2];
    end
    tf = ~has_trial_size(vars, 'x0', vector_size) || ...
      ~has_trial_size(vars, 'xopt', vector_size) || ...
      ~has_trial_size(vars, 'fval', [n1 n2]) || ~has_trial_size(vars, ...
      'iter', [n1 n2]) || ~has_trial_size(vars, 'time', [n1 n2]) ...
      || ~has_trial_size(vars, 'maxvio', [n1 n2]) || ...
      ~has_trial_size(vars, 'nexec', [n1 n2]) || ~has_trial_size(vars, ...
      'history', [n1 n2]);

    return
  end
%--------------------------------------------------------------------------
  function tf = has_trial_size(vars, name, expected_size)
  %has_trial_size - 保存変数の存在と配列サイズを照合する
  %
  %   tf = has_trial_size(vars, name, expected_size) は、履歴に変数が
  %   存在し、要求サイズと一致する場合にtrueを返す。
  %
  %   入力引数:
  %     vars          - 履歴に保存された変数名
  %     name          - 確認する変数名
  %     expected_size - 要求する配列サイズ
  %
  %   出力引数:
  %     tf - 変数の存在とサイズが一致するか

    if ~ismember(name, vars)
      tf = false;
      return
    end
    tf = isequal(size(trials, name), expected_size);

    return
  end
%--------------------------------------------------------------------------
  function [x0, history] = load_trial
  %load_trial - 指定した試行と反復回数の履歴を読み出す
  %
  %   [x0, history] = load_trial は、再開条件に対応する保存履歴を
  %   選び、再開位置の設計変数を返す。
  %
  %   入力引数:
  %     なし（外側のresumeとoptionsを参照）
  %
  %   出力引数:
  %     x0      - 再開位置の設計変数
  %     history - 再開する試行・フェーズの履歴

    idtrial_ = options.idtrial_resume;
    idphase_ = options.idphase_resume;
    if ~ismember(idphase_, phase)
      throw_err('Input', 'InvalidOptions', sprintf( ...
        '再開フェーズは1～%dの整数で指定してください（指定値: %g）', ...
        max_idphase, idphase_));
    end
    iter_ = options.iter_resume;
    missing_trial = size(resume.history, 1) < idtrial_;
    missing_phase = size(resume.history, 2) < idphase_;
    if missing_trial || missing_phase
      msg = 'Resume history(%d,%d) does not exist.';
      error('call_lsr:ResumeHistoryNotFound', msg, idtrial_, idphase_);
    end
    history = resume.history(idtrial_, idphase_);
    if iter_ == 0 && strcmp(options.algorithm, 'LSFR') && ...
        isempty(history.iter) && isfield(history.initial, 'xvar')
      x0 = history.initial.xvar;
      return
    end
    iter_index = find(history.iter == iter_);
    if numel(iter_index) ~= 1
      error('call_lsr:ResumeIterNotFound', ...
        'Resume iter %d does not exist.', iter_);
    end
    x0 = history.xvar(iter_index, :);

    return
  end
end

function validate_brb_history(data)
%validate_brb_history - BRBを含む再開履歴の探索変数形式を確認する
%
%   validate_brb_history(data) は、旧形式の降伏軸力とサブ番号を
%   材料と公称断面積として読む前に停止する。
%
%   入力引数:
%     data - 履歴から読み込んだ変数
%
%   出力引数:
%     なし

if ~isfield(data, 'brb_format') || ~isequal(data.brb_format, ...
    PRM.BRB_SOLUTION_FORMAT)
  error('YLAB:Input:BrbHistoryFormat', ...
    'BRB履歴に材料・公称断面積の形式識別情報がありません');
end

return
end
