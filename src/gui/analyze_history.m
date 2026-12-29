function [info, iter] = analyze_history(filepath)
%analyze_history - 履歴から再開できる試行とフェーズを調べる
%
%   [info, iter] = analyze_history(filepath) は最終反復を返す。
%
%   入力引数:
%     filepath - 選択した履歴ファイル
%
%   出力引数:
%     info - 読込結果、最後の試行・反復と表示メッセージ
%     iter - 各試行、各フェーズの最終反復。記録がなければNaN

info = struct('isValid', false, 'n_trial', 0, 'last_iter', 0, ...
  'message', '');
iter = [];
if isempty(filepath) || ~isfile(filepath)
  info.message = '履歴ファイルが見つかりません。';
  return
end

try
  m = matfile(filepath);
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
