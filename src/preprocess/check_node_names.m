function check_node_names(names, baseline, csv_row, block_name)
%check_node_names - 節点位置の層名と軸名が登録済みか調べる
%
%   check_node_names(names, baseline, csv_row, block_name) は、
%   登録されていない名前があれば、最初の行の元CSV行番号と名前を
%   示して停止する。登録済みの位置に節点があるかは呼び出し元で調べる。
%
%   入力引数:
%     names      - 層・X軸・Y軸またはX軸・Y軸の名前 {n×3 または n×2}
%     baseline   - 層とX軸・Y軸の名前を持つ基準線データ
%     csv_row    - 各行の元CSV行番号 [n×1]
%     block_name - 入力ブロック名
%
%   出力引数:
%     なし

label = {'層名', 'X軸名', 'Y軸名'};
list = {baseline.z.name, baseline.x.name, baseline.y.name};
% 軸名だけの表は層の列を持たない。
k = numel(label) - size(names, 2);
isfound = false(size(names));
for j = 1:size(names, 2)
  isfound(:,j) = ismember(names(:,j), list{k+j});
end
i = find(any(~isfound, 2), 1);
if ~isempty(i)
  j = find(~isfound(i,:), 1);
  reason = [label{k+j} '「' names{i,j} '」が未登録です'];
  throw_err('Input', 'NodeNotFound', block_name, csv_row(i), ...
    strjoin(names(i,:), '/'), reason);
end

return
end
