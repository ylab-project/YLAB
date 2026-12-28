function [x, previous] = load_solution(filename, has_brb, nvar)
%load_solution - 保存解から設計変数を行優先で読み込む
%
%   [x, previous] = load_solution(filename, has_brb, nvar) は、
%   設計変数欄または同形式の単独ファイルを読み込む。CHECKでの
%   比較には出力CSVの結果欄を使い、仮定断面欄は使わない。
%
%   入力引数:
%     filename - カンマ・空白区切りの保存解または出力CSV
%     has_brb - 材料・公称断面積の形式識別が必要なモデル
%     nvar - 対象モデルの設計変数の個数
%
%   出力引数:
%     x - 設計変数の行ベクトル
%     previous - 結果欄の符号と品番（結果欄がなければ空）

previous = cell(0, 2);
if nargout > 1 && has_brb
  % 出力CSVでは見出し2行と<data>の後に製品が並ぶ。
  data = fileread(filename, 'Encoding', 'Shift_JIS');
  block = regexp(data, ['(?m)^name=鉛直ブレース断面リスト' ...
    '\(メーカー製品\)\r?\n(?:[^\r\n]+\r?\n){2}<data>\r?\n' ...
    '(.*?)(?=^\r?$|^name=|\z)'], 'tokens', 'once');
  if ~isempty(block)
    pattern = '(?m)^([^,\r\n]+),[^,\r\n]*,([^,\r\n]+),';
    rows = regexp(block{1}, pattern, 'tokens');
    if ~isempty(rows)
      previous = vertcat(rows{:});
    end
  end
else
  data = fileread(filename);
end
if has_brb
  header = ['(?m)^' PRM.BRB_SOLUTION_FORMAT '[ \t]*\r?$'];
  last = regexp(data, header, 'end', 'once');
  if isempty(last)
    error('YLAB:Input:BrbSolutionFormat', ...
      'BRB保存解に材料・公称断面積の形式識別行がありません');
  end
  data = data(last + 1:end);
end
x = sscanf(strrep(data, ',', ' '), '%f')';
if has_brb && numel(x) ~= nvar
  error('YLAB:Input:BrbSolutionSize', ...
    'BRB保存解の変数数%dがモデルの変数数%dと一致しません', ...
    numel(x), nvar);
end

return
end
