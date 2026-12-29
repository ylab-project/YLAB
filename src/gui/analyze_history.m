function [info, iter] = analyze_history(filepath)
%analyze_history - 履歴から再開できる試行とフェーズを調べる
%
%   [info, iter] = analyze_history(filepath) は、GAでは再開する試行、
%   局所探索では最後のフェーズと反復を返す。
%
%   入力引数:
%     filepath - 選択した履歴ファイル
%
%   出力引数:
%     info - 読込結果、最後の試行・反復と表示メッセージ。algorithmは
%            GAの履歴だけ'GA'
%     iter - 局所探索の最終反復 [試行数×フェーズ数]。GAでは保存した
%            最後の世代 [試行数×1]。記録がなければNaN

info = struct('isValid', false, 'algorithm', '', 'n_trial', 0, ...
  'last_iter', 0, 'message', '');
iter = [];
if isempty(filepath) || ~isfile(filepath)
  info.message = '履歴ファイルが見つかりません。';
  return
end

try
  m = matfile(filepath);
  if ismember('ga_history', who(m))
    ga_history = read_ga_history(m);
    if isempty(ga_history)
      info.message = '利用できるGAの履歴がありません。';
      return
    end
    info.algorithm = 'GA';
    trials = ga_history.trials;
    saved = ~cellfun(@isempty, trials);
    evaluated = cellfun(@(t) ~isempty(t) && t.generation >= 0, trials);
    % 直近の記録を試行別に調べ、最初に再開する位置を表示する。
    iter = nan(size(trials, 2), 1);
    for k = size(trials, 2):-1:1
      % 開始条件しかない場合も直前の評価済み集団は出力できる。
      p = find(evaluated(:, k), 1, 'last');
      if ~isempty(p)
        iter(k) = trials{p, k}.generation;
      end
      p = find(saved(:, k), 1, 'last');
      if isempty(p)
        continue
      end
      t = trials{p, k};
      if k == size(trials, 2) || is_ga_trial_pending(t) || ...
          p < numel(ga_history.phase)
        last = t;
        label = sprintf('GA 試行%d フェーズ%d', t.idtrial, p);
      end
    end
    info.n_trial = last.idtrial;
    info.last_iter = last.generation;
    info.isValid = true;
    if last.generation < 0
      info.message = [label ' 初期集団の評価前'];
    else
      info.message = sprintf('%s 第%d世代まで保存済み', ...
        label, last.generation);
    end
    return
  end
  if ~all(ismember({'fval', 'iter', 'history'}, who(m)))
    info.message = '再開に必要な局所探索の履歴がありません。';
    return
  end
  iter = m.iter;
  iter(~isfinite(m.fval)) = nan;
  nt = find(any(isfinite(iter), 2), 1, 'last');
  if isempty(nt)
    info.message = '再開できるフェーズがありません。';
    return
  end
  np = find(isfinite(iter(nt, :)), 1, 'last');
  info.n_trial = nt;
  info.last_iter = iter(nt, np);
  info.message = sprintf('試行%d フェーズ%d 反復%dまで保存済み', ...
    nt, np, info.last_iter);
  info.isValid = true;
catch ME
  info.message = ['Error: ' ME.message];
end

return
end
