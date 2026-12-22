function nodez = update_zcoord(zcoord, idz_coord, node)
%update_zcoord - 構造心Z座標を節点に反映する
%
%   nodez = update_zcoord(zcoord, idz_coord, node) は、各層の
%   構造心の高さと節点の移動量から同一化後の高さを求める。
%
%   入力引数:
%     zcoord    - 各層の構造心Z座標 (mm)
%     idz_coord - 更新対象の層番号
%     node      - 節点の位置と代表節点番号
%
%   出力引数:
%     nodez - 更新後の節点Z座標 (mm)

nodez = node.z;
for i = 1:length(idz_coord)
  iz = idz_coord(i);
  istarget = node.idz == iz;
  nodez(istarget) = zcoord(iz) + node.dz(istarget);
end
% 層をまたぐ同一化では、階高更新後も最終移動先の高さを使う。
istarget = node.idrep > 0;
nodez(istarget) = nodez(node.idrep(istarget));

return
end
