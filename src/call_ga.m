function [ga_history, trial_timer] = call_ga(com, options, ga_history, ...
  p, k, xvar0, trial_timer)
%call_ga - 現在のフェーズで候補番号を整数GAで探索する
%
%   [ga_history, trial_timer] = call_ga(com, options, ga_history, ...
%   p, k, xvar0, trial_timer) は、開始個体または保存した集団から
%   探索し、世代ごとに再開位置を保存する。
%
%   入力引数:
%     com, options - 現在のフェーズの架構と計算条件
%     ga_history - モデルと照合済みの履歴。現在のフェーズの候補列を含む
%     p, k - フェーズと試行の実行順
%     xvar0 - 固定値と単一候補を反映した初期値 [1×nxvar]
%     trial_timer - この試行の計時開始値（探索前は空）
%
%   出力引数:
%     ga_history - 現在のフェーズの最終候補と停止理由を含む履歴
%     trial_timer - 次のフェーズへ引き継ぐ計時開始値

idtrial = options.idtrial;
stvals = ga_history.stvals{p};
idvar = find(cellfun(@numel, stvals) > 1);
nvar = numel(idvar);
switch options.display
  case 'Iter'
    display_mode = 'iter';
  case 'None'
    display_mode = 'off';
  otherwise
    display_mode = 'final';
end
gaoptions = optimoptions('ga', 'OutputFcn', @record, ...
  'UseVectorized', true, 'Display', display_mode, ...
  'ConstraintTolerance', PRM.TOL_MAX_VIOLATION);
limit = options.maxiter;
if isinf(limit)
  limit = 100*nvar;
end
if ~isempty(options.population_size_in_GA)
  gaoptions.PopulationSize = options.population_size_in_GA;
  % 整数GAの既定個体数ではなく、指定した集団の5%を残す。
  gaoptions.EliteCount = ceil(0.05 * gaoptions.PopulationSize);
end
if ~isempty(options.max_stall_generations_in_GA)
  gaoptions.MaxStallGenerations = options.max_stall_generations_in_GA;
end
if ~isempty(options.function_tolerance_in_GA)
  gaoptions.FunctionTolerance = options.function_tolerance_in_GA;
end

ub = reshape(cellfun(@numel, stvals(idvar)), 1, []);
fprintf('GA 履歴 %s\n', options.historyfile);
warned = false;
index = 0;
replay = false;
reason = '';
timer = [];
timeout = false;
calls = {};
trial = ga_history.trials{p, k};
if isempty(trial)
  % 前フェーズの採用寸法を現在の候補列で1個体に変換する。
  intx0 = zeros(1, nvar);
  for j = 1:nvar
    iv = idvar(j);
    [~, intx0(j)] = min(abs(stvals{iv} - xvar0(iv)));
  end
  trial = struct('idtrial', idtrial, 'generation', -1, ...
    'population', [], 'random', [], 'time', 0, 'intx', [], ...
    'exitflag', [], 'funccount', 0, 'maxconstraint', [], 'message', '');
  trial.xvar0 = xvar0;
  trial.initial = struct('random', rng, 'population', intx0, ...
    'generation', 0, 'funccount', 0, 'maxiter', limit);
  trial.part = [];
  trial.calls = cell(0, 3);
  trial.generation_funccount = 0;
  checkpoint();
end
% 断面管理の候補と上下限を切り替えた後に各ワーカーへ配布する。
worker = prepare_lsr_worker_com(com, options.do_parallel);
solve();
if trial.generation >= 0
  checkpoint();
end

return

  function solve()
  %solve - 保存位置まで照合し、一致しなければ保存集団から再開する
  %
  %   solve() は、照合中の所要時間を新しい時間上限から除く。
  %
  %   入力引数:
  %     なし（外側の試行の開始条件を参照）
  %
  %   出力引数:
  %     なし（外側の試行に最終候補と停止理由を記録）

    replay = ~isempty(trial.population);
    calls = trial.calls;
    if replay && ~isempty(trial.part)
      calls = read_ga_calls(options.historyfile, trial);
    end
    if replay && isempty(calls)
      reason = '照合できる評価履歴なし';
    end
    while true
      if ~isempty(reason)
        remaining = limit - trial.generation;
        fprintf(['GA 試行%d フェーズ%d 評価%d 照合中止（%s）。' ...
          '保存済みの第%d世代から残り%d世代を探索します。\n'], ...
          idtrial, p, index, reason, trial.generation, remaining);
        trial.part = [];
        trial.calls = cell(0, 3);
        if remaining == 0
          [points, ids] = evaluate_ga_candidates(trial.population, ...
            com, options, xvar0, stvals);
          if ~isempty(points)
            trial.intx = trial.population(ids(1), :);
            trial.maxconstraint = points(1).maxvio;
          else
            trial.maxconstraint = nan;
          end
          trial.exitflag = 0;
          trial.message = '世代上限に到達。保存集団を再評価しました。';
          return
        end
        % 以降は保存集団からの探索を再現する。
        trial.initial = struct('random', trial.random, 'population', ...
          trial.population, 'generation', trial.generation, ...
          'funccount', trial.generation_funccount, 'maxiter', ...
          remaining);
        calls = trial.calls;
        replay = false;
        reason = '';
      end
      settings = gaoptions;
      settings.InitialPopulationMatrix = trial.initial.population;
      settings.MaxGenerations = trial.initial.maxiter;
      timeout = false;
      rng(trial.initial.random);
      timer = tic;
      if ~replay
        remaining = options.maxtime;
        if isempty(trial_timer)
          trial_timer = timer;
        elseif ~isempty(remaining)
          remaining = remaining - toc(trial_timer);
          if remaining <= 0
            return
          end
        end
        if ~isempty(remaining)
          settings.MaxTime = remaining;
        end
      end
      [intx, ~, flag, out] = ga(@objfun, nvar, [], [], [], [], ...
        ones(1, nvar), ub, @nonlcon, 1:nvar, settings);
      if ~replay && isempty(reason)
        break
      end

      if isempty(reason)
        reason = '保存世代に達する前に停止';
      end
    end
    % 終了処理で追加された評価を世代完了時の履歴に含めない。
    trial.intx = intx;
    trial.exitflag = flag;
    trial.funccount = trial.initial.funccount + out.funccount;
    trial.maxconstraint = out.maxconstraint;
    trial.message = out.message;
    if flag == -5 && trial.generation >= limit
      trial.exitflag = 0;
      trial.message = '世代上限に到達しました。';
    elseif timeout && flag == -1
      trial.exitflag = -5;
      trial.message = sprintf('履歴の照合後に時間切れ（ga終了値%d）。', ...
        flag);
    end

    return
  end

  function checkpoint()
  %checkpoint - 保存に失敗した場合はフェーズごとに一度だけ警告する
  %
  %   checkpoint() は、試行全体を直近の評価完了位置まで保存する。
  %
  %   入力引数:
  %     なし（外側の試行と履歴を参照）
  %
  %   出力引数:
  %     なし（履歴ファイルを更新）

    ga_history.trials{p, k} = trial;
    [message, ga_history] = save_ga_history(options.historyfile, ...
      ga_history);
    trial = ga_history.trials{p, k};
    if isempty(message)
      if trial.generation < 0
        fprintf('GA 試行%d フェーズ%d 開始条件を保存しました。\n', ...
          idtrial, p);
      elseif isempty(trial.exitflag)
        fprintf(['GA 試行%d フェーズ%d 第%d世代まで履歴を' ...
          '保存しました。\n'], idtrial, p, trial.generation);
      else
        fprintf('GA 試行%d フェーズ%d 最終候補を保存しました。\n', ...
          idtrial, p);
      end
    elseif ~warned
      throw_warn('IO', 'FileNotWritable', 'GA履歴', ...
        sprintf('%s: %s', options.historyfile, message));
      warned = true;
    end

    return
  end

  function [state, settings, changed] = record(settings, state, action)
  %record - 世代の評価が完了した位置を記録する
  %
  %   [state, settings, changed] = record(settings, state, action) は、
  %   照合中には履歴を更新せず、一致した位置で計時を始める。
  %
  %   入力引数:
  %     settings - GAの探索条件
  %     state, action - 世代の状態と呼出し時点
  %
  %   出力引数:
  %     state - 停止指示を反映した状態
  %     settings, changed - 元の探索条件と変更なしの指定

    changed = false;
    if ~ismember(action, {'init', 'iter'})
      return
    end
    generation = trial.initial.generation + state.Generation;
    if replay
      if isempty(reason) && generation < trial.generation
        return
      end
      if isempty(reason)
        if index ~= size(calls, 1) || trial.generation_funccount ~= ...
            trial.initial.funccount + state.FunEval
          reason = '評価回数';
        elseif ~isequal(state.Population, trial.population)
          reason = '集団';
        elseif ~isequal(rng, trial.random)
          reason = '乱数状態';
        end
      end
      if ~isempty(reason)
        state.StopFlag = reason;
        return
      end
      fprintf(['GA 照合一致 試行%d フェーズ%d 世代%d ' ...
        '評価履歴%d件 %.6g秒\n'], idtrial, p, generation, index, ...
        toc(timer));
      % 照合済みの区間は再保存せず、端数の評価履歴だけを引き継ぐ。
      calls = trial.calls;
      replay = false;
      trial_timer = tic;
      return
    end
    % 再開後の途中記録に前回の最終候補と停止理由を残さない。
    trial.intx = [];
    trial.exitflag = [];
    trial.maxconstraint = [];
    trial.message = '';
    trial.generation = generation;
    trial.population = state.Population;
    trial.random = rng;
    trial.calls = calls;
    trial.time = toc(trial_timer);
    trial.generation_funccount = trial.initial.funccount + state.FunEval;
    trial.funccount = trial.generation_funccount;
    checkpoint();
    calls = trial.calls;
    if generation < limit && isinf(settings.MaxTime) ...
        && ~isempty(options.maxtime) && toc(trial_timer) >= options.maxtime
      timeout = true;
      state.StopFlag = 'maxtime';
    end

    return
  end

  function values = evaluate(intx, kind, fun)
  %evaluate - 照合できた候補だけ保存済みの評価を使う
  %
  %   values = evaluate(intx, kind, fun) は、集団の行順も含めて
  %   照合する。不一致時は再計算し、世代の終了時に停止する。
  %
  %   入力引数:
  %     intx - 候補番号 [個体数×探索変数数]
  %     kind, fun - 評価の種類と評価関数
  %
  %   出力引数:
  %     values - 個体順の評価値

    if replay && isempty(reason)
      index = index + 1;
      if index > size(calls, 1)
        reason = '評価回数';
      elseif ~strcmp(calls{index, 1}, kind)
        reason = '評価の種類';
      elseif ~isequal(calls{index, 2}, intx)
        reason = '候補番号または行順';
      else
        values = calls{index, 3};
        return
      end
    end
    xlist = int2x(intx, xvar0, stvals);
    values = evaluate_population(xlist, worker, options, fun);
    if ~replay
      calls(end+1, :) = {kind, intx, values};
    end

    return
  end

  function fval = objfun(intx)
  %objfun - 集団の目的関数値を求める
  %
  %   fval = objfun(intx) は、入力順に各個体を評価する。
  %
  %   入力引数:
  %     intx - 候補番号 [個体数×探索変数数]
  %
  %   出力引数:
  %     fval - 目的関数値の列ベクトル

    fval = evaluate(intx, 'objective', @objective_lsr_xvar);

    return
  end

  function [c, ceq] = nonlcon(intx)
  %nonlcon - 集団の非線形制約値を求める
  %
  %   [c, ceq] = nonlcon(intx) は、1個体1行の制約値を返す。
  %
  %   入力引数:
  %     intx - 候補番号 [個体数×探索変数数]
  %
  %   出力引数:
  %     c, ceq - 不等式制約と空の等式制約

    c = evaluate(intx, 'constraint', @analysis_constraint_xvar);
    ceq = [];

    return
  end
end

function values = evaluate_population(xlist, com, options, fun)
%evaluate_population - 各個体を指定された方式で評価する
%
%   values = evaluate_population(xlist, com, options, fun) は、
%   並列実行時に限ってワーカーへ配布済みの架構を使う。
%
%   入力引数:
%     xlist - 個体別の全設計変数 [個体数×nxvar]
%     com, options - 架構と計算条件
%     fun - 目的関数または制約の評価関数
%
%   出力引数:
%     values - 入力の個体順に並べた評価値

n = size(xlist, 1);
rows = cell(n, 1);
if options.do_parallel
  worker_com_cache = com.constant;
  parfor i = 1:n
    % 配布済みの定数を参照し、架構本体の再送を避ける。
    worker_com = worker_com_cache.Value; %#ok<PFBNS>
    rows{i} = feval(fun, xlist(i, :), worker_com, options);
  end
else
  for i = 1:n
    rows{i} = fun(xlist(i, :), com, options);
  end
end
values = vertcat(rows{:});

return
end

function calls = read_ga_calls(file, trial)
%read_ga_calls - 確定区間とMAT本体の評価を呼出し順に並べる
%
%   calls = read_ga_calls(file, trial) は、直近の区間から開始世代
%   までをたどり、試行と前後の世代を確認する。
%
%   入力引数:
%     file - 再開するMAT本体のパス
%     trial - 再開対象の試行
%
%   出力引数:
%     calls - 評価履歴。区間が欠けた場合は照合せずに空を返す。

calls = {};
part = trial.part;
blocks = {trial.calls};
generation = trial.generation;
folder = [file '.parts'];
while ~isempty(part)
  % 読込先はMAT本体と一緒に移動した専用フォルダ内に限る。
  path = folder;
  try
    if isempty(regexp(part.file, '^[\w-]+\.mat$', 'once'))
      break
    end
    path = fullfile(folder, part.file);
    block = load(path, '-mat');
    if block.idtrial ~= trial.idtrial || part.generation > generation ...
        || block.generation ~= part.generation || block.first < ...
        trial.initial.generation || block.first >= block.generation ...
        || (~isempty(block.part) && block.part.generation ~= block.first)
      break
    end
    if ~iscell(block.calls) || size(block.calls, 2) ~= 3 ...
        || isempty(block.calls) || ~all(cellfun(@(x, y) isnumeric(y) ...
        && size(x, 1) == size(y, 1), block.calls(:, 2), block.calls(:, 3)))
      break
    end
    part = block.part;
    generation = block.first;
    blocks{end+1} = block.calls; %#ok<AGROW>
  catch ME
    fprintf('GA 評価履歴を読み込めません。%s\n', ME.message);
    break
  end
end
if ~isempty(part) || generation ~= trial.initial.generation
  throw_warn('IO', 'FileNotFound', '照合可能なGAの評価履歴', path);
  return
end
calls = vertcat(blocks{end:-1:1});

return
end
