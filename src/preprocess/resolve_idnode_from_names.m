function idnode = resolve_idnode_from_names(names, csv_row, ...
  block_name, com)
%resolve_idnode_from_names - 節点への直接指定を節点番号に対応付ける
%
%   idnode = resolve_idnode_from_names(names, csv_row, block_name, com)
%   は、各行の層名と軸名から同一化後に有効な節点を求める。該当する
%   節点がない行は、ブロック名・CSV行番号・位置を示してエラーとする。
%
%   入力引数:
%     names      - 層・X軸・Y軸の名前 {n×3}
%     csv_row    - 各行の元CSV行番号 [n×1]
%     block_name - エラーに示す入力ブロック名
%     com        - 基準線と節点を持つ共通データ
%
%   出力引数:
%     idnode - 節点番号 [n×1]

check_node_names(names, com.baseline, csv_row, block_name);
n = size(names, 1);
idnode = zeros(n, 1);
for ir = 1:n
  idnode(ir) = find_idnode_from_names(names{ir,:}, com);
  if idnode(ir) == 0
    throw_err('Input', 'NodeNotFound', block_name, csv_row(ir), ...
      strjoin(names(ir,:), '/'), '指定位置に有効な節点がありません');
  end
end

return
end
