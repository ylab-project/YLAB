function warn_obsolete_maxiter(options, dbc)
%warn_obsolete_maxiter - 廃止された反復上限をファイルごとに通知する
%
%   warn_obsolete_maxiter(options, dbc) は、ログの準備後に
%   廃止されたキーの元の行番号と指定値をまとめて表示する。
%
%   入力引数:
%     options - 入力CSVとオプションCSVのパス
%     dbc - 読込済みの入力ブロック
%
%   出力引数:
%     なし

[data, rows] = dbc.get_data_block('最適化条件');
if ~isempty(data)
  ids = find(strcmp(data(:, 1), 'maxiter_in_LS'));
  if ~isempty(ids)
    items = strings(numel(ids), 1);
    for k = 1:numel(ids)
      j = ids(k);
      value = '値なし';
      if size(data, 2) >= 2 && ~isempty(data{j, 2}) ...
          && ~isa(data{j, 2}, 'missing')
        value = strtrim(string(data{j, 2}));
        if ismissing(value) || strlength(value) == 0
          value = '値なし';
        end
      end
      items(k) = sprintf('%d行目=%s', rows(j), value);
    end
    throw_warn('Input', 'ObsoleteMaxiterOption', options.inputfile, ...
      strjoin(items, '、'));
  end
end
if isempty(options.optionfile)
  return
end
lines = readlines(options.optionfile);
items = strings(size(lines));
pattern = '^\s*"?maxiter_in_LS"?\s*,([^,]*)';
for j = 1:numel(lines)
  token = regexp(char(lines(j)), pattern, 'tokens', 'once');
  if ~isempty(token)
    value = strtrim(token{1});
    if isempty(value) || strcmp(value, '""')
      value = '値なし';
    end
    items(j) = sprintf('%d行目=%s', j, value);
  end
end
items = items(strlength(items) > 0);
if ~isempty(items)
  throw_warn('Input', 'ObsoleteMaxiterOption', options.optionfile, ...
    strjoin(items, '、'));
end

return
end
