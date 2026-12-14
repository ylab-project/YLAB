function [lm_girder_weight, weight_deduct] = calc_girder_weight_length( ...
  member, node, cxl, section, secdim, Df_foundation, coord_shift)
%calc_girder_weight_length - 梁荷重計算用の部材長を算出
%
%   [lm_girder_weight, weight_deduct] = calc_girder_weight_length( ...
%     member, node, cxl, section, secdim, Df_foundation, coord_shift)
%   は、大梁の自重・仕上重量計算に使う柱面間の内法長さを計算する。
%   SS7計算編4.1.1による。
%
%   入力引数:
%     member        - 梁と接続柱の配置
%     node          - 節点構造体（x, y, z_standard, idx, idy）
%     cxl           - 標準系の梁軸方向余弦 [nmeg×3]
%     section       - 柱・梁断面と統一断面番号
%     secdim        - 断面寸法配列 [nsec×ncol]
%     Df_foundation - 基礎柱面寸法配列 [nsec×1]（統一断面ID→Df）
%     coord_shift   - 構造心と通り心のズレ（任意。
%                     .x [nblx×1], .y [nbly×1]）
%
%   出力引数:
%     lm_girder_weight - 梁荷重計算用の部材長配列 [nmeg×1]
%     weight_deduct    - 符号付き自重控除長 [nmeg×2]（列1: i端,
%                        列2: j端。通り心まで端の基準点補正を含み、
%                        節点の外側へ延びる場合は負値）
%
%   備考:
%     - 斜め梁・節点上下移動の場合は、数量用の標準系座標
%       node.z_standard と標準系方向余弦 cxl を使う。
%     - 柱と梁の構造種別により、同種別（RC-RC, S-S）は柱面まで、
%       S柱（基礎柱あり）-RC梁は基礎柱面まで、S柱（基礎柱なし）-RC梁は
%       通り心までとする。
%     - 通し梁（一本部材）の両端以外（中間節点）は通り心までとする
%       （柱面減算なし）。
%     - 「通り心まで」となる梁端（一本部材の中間端、柱面控除がゼロに
%       なる異種構造の組合せ）は、寄り反映後の構造心節点ではなく
%       通り心を基準とする。通り心と構造心のズレは coord_shift で
%       受け取り、梁軸方向に投影して自重控除長へ加算する。
%       柱面まで端は構造心基準を維持する（柱寄りが通りごとに一様な
%       場合は柱心に一致する。柱ごとに寄りが異なる一般ケースは未対応）。

member_girder = member.girder;
idnode1 = member_girder.idnode1;
idnode2 = member_girder.idnode2;

% 梁端間の標準系3D距離
dz = abs(node.z_standard(idnode2) - node.z_standard(idnode1));
dx = node.x(idnode2) - node.x(idnode1);
dy = node.y(idnode2) - node.y(idnode1);
horizontal = sqrt(dx.^2 + dy.^2);
lm_girder_weight = sqrt(dz.^2 + horizontal.^2);

% 積算と同じ柱を選び、RC柱では荷重剛性用の寸法を参照する。
[idsec_face, angle, is_foundation] = select_column_face(member, section);
Dc = [0 0; calc_column_outer_size(secdim, section.property.type, 3)];
face_x = reshape(Dc(idsec_face + 1, 1), size(idsec_face));
face_y = reshape(Dc(idsec_face + 1, 2), size(idsec_face));
face_x(is_foundation) = Df_foundation(idsec_face(is_foundation));
face_y(is_foundation) = face_x(is_foundation);
weight_deduct = calc_girder_face_deduct(face_x, face_y, cxl, angle);

% 通り心まで端の基準点補正
% 柱面控除に、構造心節点から通り心へ戻すズレを梁軸方向に投影して
% 加えたものを自重控除長とする（i端は減算、j端は加算）。節点の
% 外側へ延びる場合は負の控除になる。通りに載らない節点はズレ0で
% 補正されない。
if nargin >= 7 && ~isempty(coord_shift)
  faces = {member_girder.idmec1, member_girder.idmec2};
  node_sx = zeros(size(node.x));
  node_sy = zeros(size(node.y));
  has_x = node.idx > 0;
  has_y = node.idy > 0;
  node_sx(has_x) = coord_shift.x(node.idx(has_x));
  node_sy(has_y) = coord_shift.y(node.idy(has_y));
  idnode_end = {idnode1, idnode2};
  sgn = [-1 1];
  for iend = 1:2
    s_axis = node_sx(idnode_end{iend}).*cxl(:,1) ...
      + node_sy(idnode_end{iend}).*cxl(:,2);
    mask = (any(faces{iend} > 0, 2) & idsec_face(:, iend) == 0) | ...
      (is_foundation(:, iend) & face_x(:, iend) == 0) | ...
      member_girder.isthrough(:, iend);
    weight_deduct(mask, iend) = weight_deduct(mask, iend) ...
      + sgn(iend)*s_axis(mask);
  end
end
lm_girder_weight = lm_girder_weight - sum(weight_deduct, 2);

return
end
