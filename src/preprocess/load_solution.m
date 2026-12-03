function x = load_solution(filename, has_brb, nvar)
%load_solution - 保存解から設計変数を行優先で読み込む
%
%   x = load_solution(filename, has_brb, nvar) は、BRBのあるモデルでは
%   現行形式の設計変数欄または同形式の単独ファイルを読み込む。
%
%   入力引数:
%     filename - カンマ・空白区切りの保存解または出力CSV
%     has_brb - 材料・公称断面積の形式識別が必要なモデル
%     nvar - 対象モデルの設計変数の個数
%
%   出力引数:
%     x - 設計変数の行ベクトル

data = fileread(filename);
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
