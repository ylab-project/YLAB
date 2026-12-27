function best = select_best_lsr_history(histories, trial_ids, max_idphase)
%select_best_lsr_history - 全試行・全フェーズのLSR履歴から最良解を選ぶ
%
%   best = select_best_lsr_history(histories, trial_ids, max_idphase) は、
%   試行とフェーズを通じて初期点、採用点、LSFRで評価した許容解を
%   比較する。許容解がなければ初期点と採用点から選ぶ。目的関数値か
%   制約違反量が有限でない点は比較しない。
%
%   入力引数:
%     histories   - 試行×フェーズのLSR履歴構造体配列
%     trial_ids   - 比較対象の試行番号
%     max_idphase - 比較対象とする最大フェーズ番号
%
%   出力引数:
%     best - 最良解、評価時の断面（記録なしは空）と選択元

best = struct([]);
trial_ids = unique(trial_ids);
for idtrial = trial_ids(:)'
  trial_best = struct([]);
  for idphase = 1:max_idphase
    if idtrial > size(histories, 1) || idphase > size(histories, 2)
      continue
    end
    history = histories(idtrial, idphase);
    % 直近の更新記録がこのフェーズの最良許容解。評価断面を優先する。
    if isfield(history, 'best_feasible') && ~isempty(history.best_feasible)
      point = history.best_feasible(end);
      candidate = create_candidate(point.xvar, point.fval, point.vio, ...
        idtrial, idphase, point.iter, point.secdim);
      trial_best = select_better(trial_best, candidate);
    end
    trial_best = select_history_initial(trial_best, history, ...
      idtrial, idphase);
    trial_best = select_history_iterations(trial_best, history, ...
      idtrial, idphase);
  end
  best = select_better(best, trial_best);
end
if isempty(best)
  error('select_best_lsr_history:NoResult', ...
    'No valid result exists in the specified LSR histories.');
end

return
end

function best = select_history_initial(best, history, idtrial, idphase)
%select_history_initial - フェーズの初期点を選択候補へ加える
%
%   best = select_history_initial(best, history, idtrial, idphase) は、
%   フェーズの初期点とこれまでの最良解を比較する。
%
%   入力引数:
%     best, history - 最良解と比較するフェーズの履歴
%     idtrial, idphase - 試行番号とフェーズ番号
%
%   出力引数:
%     best - 初期点を含めた最良解

if ~isfield(history, 'initial') || isempty(history.initial) ...
    || ~isfield(history.initial, 'xvar')
  return
end
candidate = create_candidate(history.initial.xvar, ...
  history.initial.fval, history.initial.vio, idtrial, idphase, 0, []);
best = select_better(best, candidate);

return
end

function best = select_history_iterations(best, history, idtrial, idphase)
%select_history_iterations - フェーズの採用履歴を選択候補へ加える
%
%   best = select_history_iterations(best, history, idtrial, idphase)
%   は、各反復の採用点を順に比較する。
%
%   入力引数:
%     best, history - 最良解と比較するフェーズの履歴
%     idtrial, idphase - 試行番号とフェーズ番号
%
%   出力引数:
%     best - 採用点を含めた最良解

required = {'xvar', 'fval', 'vio'};
if ~all(isfield(history, required)) || isempty(history.xvar)
  return
end
candidate_count = min([size(history.xvar, 1), numel(history.fval), ...
  size(history.vio, 1)]);
for index = 1:candidate_count
  candidate = create_candidate(history.xvar(index, :), ...
    history.fval(index), history.vio(index, :), idtrial, idphase, ...
    index, []);
  best = select_better(best, candidate);
end

return
end

function candidate = create_candidate(xvar, fval, vio, idtrial, ...
    idphase, history_index, secdim)
%create_candidate - 履歴の評価値から比較用の候補を作る
%
%   candidate = create_candidate(xvar, fval, vio, idtrial, idphase, ...
%     history_index, secdim) は、評価時の断面と選択元を候補に添える。
%
%   入力引数:
%     xvar, fval, vio - 設計変数、目的関数値、制約違反量
%     idtrial, idphase - 試行番号とフェーズ番号
%     history_index - 反復番号（初期点は0）
%     secdim - 評価時の断面（記録なしは空）
%
%   出力引数:
%     candidate - 比較用候補（評価値が無効な場合は空）

% maxは既定でNaNを無視するので、NaNを残して最大違反量を求める。
maxvio = max(vio, [], 2, 'includenan');
if isempty(xvar) || ~isscalar(fval) || ~isscalar(maxvio) ...
    || ~isfinite(fval) || ~isfinite(maxvio)
  candidate = struct([]);
  return
end
candidate = struct('xvar', xvar, 'fval', fval, 'maxvio', maxvio, ...
  'idtrial', idtrial, 'idphase', idphase, 'history_index', ...
  history_index, 'secdim', secdim);

return
end

function best = select_better(best, candidate)
%select_better - is_better_lsr_pointの規則で候補を比較する
%
%   best = select_better(best, candidate) は、改善した候補だけを採る。
%
%   入力引数:
%     best, candidate - これまでの最良解と比較する候補
%
%   出力引数:
%     best - 比較後の最良解

if isempty(candidate)
  return
end
if isempty(best) || is_better_lsr_point(candidate.fval, ...
    candidate.maxvio, best.fval, best.maxvio)
  best = candidate;
end

return
end
