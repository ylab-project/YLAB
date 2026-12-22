function [idnode, idx, idy, idz] = find_idnode_from_names(story_name, ...
  xaxis_name, yaxis_name, com)
%find_idnode_from_names - 層・X軸・Y軸の名前から有効な節点を求める
%
%   [idnode, idx, idy, idz] = find_idnode_from_names(story_name, ...
%     xaxis_name, yaxis_name, com) は、節点への直接指定を同一化後の
%   節点に限り、移動元の節点番号は返さない。部材の配置では、通りと
%   層の番号を find_idnode_from_idxyz に渡して移動先を求める。
%
%   入力引数:
%     story_name - 層名
%     xaxis_name - X軸名
%     yaxis_name - Y軸名
%     com        - 共通オブジェクト
%
%   出力引数:
%     idnode        - 有効な節点番号。該当しなければ0
%     idx, idy, idz - 通りと層の番号。登録されていない名前は0

baseline = com.baseline;
[~, idx] = ismember(xaxis_name, baseline.x.name);
[~, idy] = ismember(yaxis_name, baseline.y.name);
[~, idz] = ismember(story_name, baseline.z.name);

node = com.node;
idnode = find(node.idx == idx & node.idy == idy & node.idz == idz & ...
  node.idrep == 0, 1);
if isempty(idnode)
  idnode = 0;
end

return
end
