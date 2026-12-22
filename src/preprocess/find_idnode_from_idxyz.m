function idnode = find_idnode_from_idxyz(idx, idy, idz, node)
%find_idnode_from_idxyz - 通りと層の番号から代表節点を求める
%
%   idnode = find_idnode_from_idxyz(idx, idy, idz, node) は、
%   同一化された節点では登録済みの最終移動先を返す。
%
%   入力引数:
%     idx, idy, idz - 通りと層の番号 [n×1]
%     node - 代表節点番号を含む節点情報
%
%   出力引数:
%     idnode - 節点番号 [n×1]（該当する節点がない場合は0）

idnode = zeros(numel(idx),1);
for i = 1:numel(idx)
  in = find(node.idx == idx(i) & node.idy == idy(i) & ...
    node.idz == idz(i), 1);
  if ~isempty(in)
    if node.idrep(in) > 0
      in = node.idrep(in);
    end
    idnode(i) = in;
  end
end

return
end
