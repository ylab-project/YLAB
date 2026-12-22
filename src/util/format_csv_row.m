function row_text = format_csv_row(csv_row, names)
%format_csv_row - 入力行のCSV行番号と位置の名前を文字列にする
%
%   row_text = format_csv_row(csv_row, names) は、警告とエラーに示す
%   入力行を「CSV 12行 RFL/X1/Y1」の形で返す。
%
%   入力引数:
%     csv_row - 元CSV行番号
%     names   - 位置を表す名前 {1×n}
%
%   出力引数:
%     row_text - 入力行を示す文字列 (char)

row_text = sprintf('CSV %d行 %s', csv_row, strjoin(names, '/'));

return
end
