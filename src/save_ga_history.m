function [message, ga_history] = save_ga_history(file, ga_history)
%save_ga_history - 評価履歴を区間ごとに確定し、再開位置を保存する
%
%   [message, ga_history] = save_ga_history(file, ga_history) は、
%   評価を10世代ごとに分け、次のフェーズや試行に進むときに
%   端数も保存する。
%
%   入力引数:
%     file - 再開用のMATファイル名
%     ga_history - 全試行の履歴。trialsは {フェーズ, 試行}、stvalsは
%                  フェーズ別の候補列
%
%   出力引数:
%     message - 保存できなかった理由。成功した場合は空
%     ga_history - 確定済みの区間をファイル参照に置き換えた履歴

% 試行ごとに到達フェーズが異なるので未着手の欄は処理しない。
ids = find(~cellfun(@isempty, ga_history.trials));
for k = ids(:)'
  t = ga_history.trials{k};
  first = t.initial.generation;
  if ~isempty(t.part)
    first = t.part.generation;
  end
  if isempty(t.calls) || t.generation <= first
    continue
  end
  if t.generation - first < PRM.GA_HISTORY_INTERVAL && ...
      (k == ids(end) || isempty(t.exitflag))
    continue
  end
  folder = [file '.parts'];
  if ~isfolder(folder)
    [ok, message] = mkdir(folder);
    if ~ok
      return
    end
  end
  % 直前のMAT本体からも参照できるよう、確定した区間は変更しない。
  [~, id] = fileparts(tempname(folder));
  name = [id '.mat'];
  block = struct('idtrial', t.idtrial, 'first', first, 'generation', ...
    t.generation, 'part', t.part, 'calls', {t.calls});
  message = save_verified(fullfile(folder, name), block);
  if ~isempty(message)
    return
  end
  t.part = struct('file', name, 'generation', t.generation);
  t.calls = cell(0, 3);
  ga_history.trials{k} = t;
end
message = save_verified(file, struct('ga_history', ga_history));

return
end

function message = save_verified(file, data)
%save_verified - 読み戻して確認した履歴だけを保存する
%
%   message = save_verified(file, data) は、更新前のMAT本体を残し、
%   同じフォルダ内の一時ファイルと入れ替える。
%
%   入力引数:
%     file - MAT本体または分割した評価履歴の保存先
%     data - 保存する変数をフィールドに持つ構造体
%
%   出力引数:
%     message - 失敗した理由。成功した場合は空

folder = fileparts(file);
if isempty(folder)
  folder = pwd;
end
tmp = [tempname(folder) '.mat'];
cleanup = onCleanup(@() remove_temporary_file(tmp));

% 保存中の入出力エラーだけを通知し、解析のエラーは捕捉しない。
try
  save(tmp, '-struct', 'data', '-v7.3');
  if ~isequaln(load(tmp), data)
    message = '一時ファイルの内容が保存データと一致しません。';
    return
  end
catch ME
  message = ME.message;
  return
end

if isfile(file)
  [ok, message] = copyfile(file, [file '.bak']);
  if ~ok
    return
  end
end
[ok, message] = movefile(tmp, file);
if ok
  message = '';
end

return
end

function remove_temporary_file(file)
%remove_temporary_file - 未確定の履歴だけを削除する
%
%   remove_temporary_file(file) は、保存に失敗した場合に
%   作業中の一時ファイルだけを削除する。
%
%   入力引数:
%     file - 今回作成した一時ファイル名
%
%   出力引数:
%     なし

if isfile(file)
  delete(file);
end

return
end
