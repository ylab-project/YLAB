function [lm_girder_weight, weight_deduct] = calc_girder_weight_length( ...
  member, node, secdim, stype, face, cbsDf, coord_shift)
%calc_girder_weight_length - 梁荷重計算用の部材長を算出
%
%   [lm_girder_weight, weight_deduct] = calc_girder_weight_length( ...
%     member, node, secdim, stype, face, cbsDf, coord_shift)
%   は、大梁の自重・仕上重量計算に使う柱面間の内法長さを計算する。
%   SS7計算編4.1.1による。
%
%   入力引数:
%     member        - 梁と接続柱の配置
%     node          - 節点構造体（x, y, idx, idy）
%     secdim        - 断面寸法配列 [nsec×ncol] (mm)
%     stype         - 断面タイプ [nsec×1]
%     face          - 梁のidsec、lm、cxlとS梁の積算・RC梁の自重に
%                     使う柱面（idsec_face、angle、idseccb_face、
%                     is_foundation）
%     cbsDf         - 柱脚断面の基礎柱の幅 [ncb×1] (mm)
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
%     - 梁の長さと方向余弦は、積算と同じ標準系の値（face.lm・face.cxl）
%       を使う。斜め梁・節点上下移動の場合も数量用の標準系座標による。
%     - S梁はRC柱があればRC柱、なければS柱のうち最も遠い柱面を
%       採る。RC梁はRC柱を優先し、S柱だけの支点では基礎柱面まで、
%       基礎柱のないS柱では通り心までとする。
%     - 通し梁（一本部材）の両端以外（中間節点）は通り心までとする
%       （柱面減算なし）。
%     - 「通り心まで」となる梁端（一本部材の中間端、柱面控除がゼロに
%       なる異種構造の組合せ）は、寄り反映後の構造心節点ではなく
%       通り心を基準とする。通り心と構造心のズレは coord_shift で
%       受け取り、梁軸方向に投影して自重控除長へ加算する。
%       柱面まで端は構造心基準を維持する（柱寄りが通りごとに一様な
%       場合は柱心に一致する。柱ごとに寄りが異なる一般ケースは未対応）。

member_girder = member.girder;

idmec = {member_girder.idmec1, member_girder.idmec2};
Dc = [0 0; calc_column_outer_size(secdim, stype, 3)];
[face_x, face_y] = calc_column_face_dimension(Dc, face, cbsDf);
weight_deduct = calc_girder_face_deduct(face_x, face_y, face.cxl, ...
  face.angle);

% S梁はRC柱を優先し、断面を変更するたびに最も遠い柱面を選ぶ。
idsec = [0; member.property.idsec(member.column.idme)];
angle = [0; member.column.angle];
is_rc = [false; stype == PRM.RCRS];
is_steel_g = stype(face.idsec) ~= PRM.RCRS;
for iend = 1:2
  mask = is_steel_g & ~member_girder.isthrough(:, iend);
  ic = idmec{iend}(mask, :) + 1;
  idc = reshape(idsec(ic), size(ic));
  is_rc_column = reshape(is_rc(idc + 1), size(ic));
  idc(~is_rc_column & any(is_rc_column, 2)) = 0;
  Dx = reshape(Dc(idc + 1, 1), size(ic));
  Dy = reshape(Dc(idc + 1, 2), size(ic));
  an = reshape(angle(ic), size(ic));
  deduct = calc_girder_face_deduct(Dx, Dy, face.cxl(mask, :), an);
  weight_deduct(mask, iend) = max(deduct, [], 2);
end

% 通り心まで端の基準点補正
% 柱面控除に、構造心節点から通り心へ戻すズレを梁軸方向に投影して
% 加えたものを自重控除長とする（i端は減算、j端は加算）。節点の
% 外側へ延びる場合は負の控除になる。通りに載らない節点はズレ0で
% 補正されない。
if nargin >= 7 && ~isempty(coord_shift)
  node_sx = zeros(size(node.x));
  node_sy = zeros(size(node.y));
  has_x = node.idx > 0;
  has_y = node.idy > 0;
  node_sx(has_x) = coord_shift.x(node.idx(has_x));
  node_sy(has_y) = coord_shift.y(node.idy(has_y));
  idnode_end = {member_girder.idnode1, member_girder.idnode2};
  sgn = [-1 1];
  for iend = 1:2
    s_axis = node_sx(idnode_end{iend}).*face.cxl(:,1) ...
      + node_sy(idnode_end{iend}).*face.cxl(:,2);
    % 接続柱があっても柱面を控除しない梁端と、通し梁の中間端を補正する。
    mask = (any(idmec{iend} > 0, 2) & weight_deduct(:, iend) == 0) | ...
      member_girder.isthrough(:, iend);
    weight_deduct(mask, iend) = weight_deduct(mask, iend) ...
      + sgn(iend)*s_axis(mask);
  end
end
lm_girder_weight = face.lm - sum(weight_deduct, 2);

return
end
