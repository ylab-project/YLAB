function [xvar, exitflag, options] = run_ga(com, options)
%run_ga - GAの初期解評価、履歴の再開、途中解出力、探索を実行する
%
%   [xvar, exitflag, options] = run_ga(com, options) は、各試行の
%   最終フェーズで得た解を比較する。探索が必要な場合だけ整数GAを
%   呼び出す。
%
%   入力引数:
%     com - 架構と断面の共通データ
%     options - 入力と起動時の指定を反映した計算条件
%
%   出力引数:
%     xvar - 採用した設計変数 [nxvar×1]。途中解出力では空
%     exitflag - YLABの終了値
%     options - 再開条件と保存先を反映した計算条件

if options.do_export_interim
  % 探索しないので、探索条件の指定を既定値に戻して履歴の値を使う。
  defaults = CommonOption();
  for name = PRM.ALL_OPT_LIMIT_NAMES
    options.(name{1}) = defaults.(name{1});
  end
elseif ~isempty(options.matfile) && options.maxiter == 0
  throw_err('Input', 'InvalidOptions', ...
    '初期解評価とGAの履歴再開は同時に指定できません。');
end
if options.maxiter == 0
  options.idtrial = options.iter_set(1);
  options = set_optimization_phase(com, options, 1);
  xvar0 = prepare_ga_variables(com, options);
  secdim = com.secmgr.findNearestSection(xvar0, options);
  xvar = write_back_xvar(secdim, com, options);
  xvar = xvar(:);
  exitflag = PRM.EXITFLAG_MAXITER;
  return
end

if ~isempty(options.matfile)
  if strcmpi(options.outputfile, options.matfile)
    throw_err('Input', 'InvalidOptions', ...
      'GAの履歴と結果CSVには別のファイルを指定してください。');
  end
  options.historyfile = options.matfile;
else
  file = options.historyfile;
  if isfile(file) || isfolder([file '.parts'])
    % 再実行時も既存の履歴を上書きしない。
    folder = options.workdirpath;
    if isempty(folder)
      folder = pwd;
    end
    options.historyfile = [tempname(folder) '.mat'];
  end
end
[ga_history, options] = load_ga_history(com, options);
if options.do_export_interim
  export_ga_interim(ga_history, com, options);
  exitflag = 0;
  xvar = [];
  return
end

fprintf('許容判定の基準値 探索 %.12g 結果CSV %.12g\n', ...
  PRM.TOL_MAX_VIOLATION, options.tau);
best = struct([]);
ready = false;
for k = 1:numel(options.iter_set)
  [point, flag, ga_history, ready] = run_trial(com, options, ...
    ga_history, k, ready);
  if isempty(point)
    continue
  end
  % 最終フェーズの解を優先する。全試行が途中で時間切れなら、
  % 最も先まで評価したフェーズの解だけを比較する。
  if isempty(best) || point.idphase > best.idphase || ...
      (point.idphase == best.idphase && is_better_lsr_point( ...
      point.fval, point.maxvio, best.fval, best.maxvio))
    best = point;
    exitflag = get_ga_exitflag(flag, best.maxvio);
  end
end
if isempty(best)
  throw_err('Internal', 'NoResult', ...
    '比較できるGAの試行結果がありません。');
end
options.idtrial = best.idtrial;
options = set_optimization_phase(com, options, best.idphase);
xvar = best.xvar(:);

return
end

function [point, flag, ga_history, ready] = run_trial(com, options, ...
  ga_history, k, ready)
%run_trial - 直前の採用断面を引き継いで1試行の全フェーズを探索する
%
%   [point, flag, ga_history, ready] = run_trial(com, options, ...
%   ga_history, k, ready) は、最後に評価したフェーズの解と試行の
%   停止理由を返す。
%
%   入力引数:
%     com, options - 架構と計算条件
%     ga_history - 照合済みの履歴
%     k - 試行範囲内の位置
%     ready - 探索の実行環境を確認済みならtrue
%
%   出力引数:
%     point - 最終フェーズの解。時間切れでは直近の評価済みの解
%     flag - 試行終了時のGA終了値
%     ga_history - 探索後の履歴
%     ready - この試行までに実行環境を確認していればtrue

idtrial = options.iter_set(k);
options.idtrial = idtrial;
rng(idtrial);
trial_timer = [];
point = struct([]);
flag = 0;
for p = 1:numel(ga_history.phase)
  options = set_optimization_phase(com, options, ga_history.phase(p));
  % 表示は探索順とし、旧形式の全候補による探索も第1フェーズとする。
  fprintf('GA 試行%d フェーズ%d\n', idtrial, p);
  if p > size(ga_history.trials, 1) || k > size(ga_history.trials, 2)
    ga_history.trials{p, k} = [];
  end
  trial = ga_history.trials{p, k};
  if isempty(trial)
    [xvar0, stvals] = prepare_ga_variables(com, options);
    ga_history.stvals{p} = stvals;
  else
    xvar0 = trial.xvar0;
    stvals = ga_history.stvals{p};
  end

  if ~any(cellfun(@numel, stvals) > 1)
    % このフェーズで全変数が確定しても次の候補追加で探索し得る。
    intx = zeros(1, 0);
    flag = 0;
  else
    if isempty(trial) || is_ga_trial_pending(trial)
      if ~ready
        % コア数の取得に1秒以上かかるので最初の探索の前だけ確認する。
        check_ga(options);
        if options.do_parallel
          start_parpool(options.num_workers);
        end
        ready = true;
      end
      [ga_history, trial_timer] = call_ga(com, options, ga_history, ...
        p, k, xvar0, trial_timer);
      trial = ga_history.trials{p, k};
      if trial.generation < 0
        % 初期集団の評価前に時間切れなら直前のフェーズの解を返す。
        flag = -5;
        break
      end
    end
    % 完了済みのフェーズを読み直す場合も次の乱数列を一致させる。
    rng(trial.random);
    flag = trial.exitflag;
    fprintf(['GA 試行%d フェーズ%d 世代%d 評価%d 終了値%d ' ...
      '最大制約値%.12g 許容%d\n'], idtrial, p, trial.generation, ...
      trial.funccount, flag, trial.maxconstraint, ...
      trial.maxconstraint <= PRM.TOL_MAX_VIOLATION);
    fprintf('GA 停止理由 %s\n', trial.message);
    intx = trial.intx;
  end
  % 候補がない場合は、評価値が有限でない場合と同じく試行を除外する。
  point = struct([]);
  if size(intx, 1) == 1 && all(isfinite(intx))
    point = evaluate_ga_candidates(intx, com, options, xvar0, stvals);
  end
  if isempty(point)
    fprintf('試行%d フェーズ%dは有効な候補がないため除外します。\n', ...
      idtrial, p);
    break
  end
  fprintf('YLAB 目的関数値%.12g 最大違反量%.12g 探索時の許容%d\n', ...
    point.fval, point.maxvio, point.maxvio <= PRM.TOL_MAX_VIOLATION);
  % 途中の解は次の初期個体に使い、フェーズ間で順位を付けない。
  point.idtrial = idtrial;
  point.idphase = options.idphase;
  if flag == -5 || (p < numel(ga_history.phase) && ...
      ~isempty(options.maxtime) && ~isempty(trial_timer) && ...
      toc(trial_timer) >= options.maxtime)
    flag = -5;
    break
  end
  % 候補追加で番号がずれるため、番号ではなく採用寸法を渡す。
  options.x0 = point.xvar(:)';
end

return
end

function check_ga(options)
%check_ga - 探索が必要な場合だけ集団サイズと実行環境を確認する
%
%   check_ga(options) は、整数GAを実行できない場合に理由を通知する。
%
%   入力引数:
%     options - GAの計算条件
%
%   出力引数:
%     なし

if isequal(options.population_size_in_GA, 1)
  throw_err('Input', 'InvalidOptions', ...
    'GAで探索する場合は集団サイズを2以上にしてください。');
end
if isdeployed && isempty(which('call_ga'))
  throw_err('Env', 'GaUnavailable', ...
    'この配布版にはGAの探索機能が含まれていません。');
elseif ~isdeployed && isempty(which('ga'))
  throw_err('Env', 'GaUnavailable', ...
    'GAの探索にはGlobal Optimization Toolboxが必要です。');
end

return
end
