function lfgirder = comp_face_length_girder(secdim, stype, Df_member, ...
  cxl, idsup2n, member)
%comp_face_length_girder - 構造心から梁端の柱面までの距離を求める
%
%   lfgirder = comp_face_length_girder(secdim, stype, Df_member, cxl, ...
%     idsup2n, member) は、各梁端の柱面までの距離を梁の材軸方向に
%   求める。接続柱の外形と、支点のある梁端では柱脚断面の基礎柱の幅を
%   柱の回転に合わせて回し、最も遠い柱面までとする。
%
%   入力引数:
%     secdim    - 断面寸法 [nsec×ncol] (mm)
%     stype     - 断面タイプ [nsec×1]
%     Df_member - 柱脚断面の基礎柱の幅 [nme×1] (mm)
%     cxl       - 梁軸方向余弦 [nmeg×3]
%     idsup2n   - 支点節点ID [nsup×1]
%     member    - 梁端の接続柱、柱の断面と回転角
%
%   出力引数:
%     lfgirder - 梁端のフェイス位置 [nmeg×2] (mm)

mc = member.column;
mg = member.girder;
idmc2s = member.property.idsec(mc.idme);
outer_size = [0 0; calc_column_outer_size(secdim(idmc2s, :), ...
  stype(idmc2s), 1)];
Df = [0; Df_member(mc.idme)];
angle = [0; mc.angle];
idmg2n = [mg.idnode1 mg.idnode2];
idmec = {mg.idmec1, mg.idmec2};
lfgirder = zeros(size(idmg2n));
for j = 1:2
  ic = idmec{j} + 1;
  % 基礎柱の幅は支点のある梁端だけで柱の外形と比べる。
  D = reshape(Df(ic), size(ic)) .* ismember(idmg2n(:, j), idsup2n);
  Dx = reshape(outer_size(ic, 1), size(ic));
  Dy = reshape(outer_size(ic, 2), size(ic));
  an = reshape(angle(ic), size(ic));
  % 柱ごとに回転した外形の柱面までの距離を求め、最も遠い柱面とする。
  deduct = calc_girder_face_deduct(max(Dx, D), max(Dy, D), cxl, an);
  lfgirder(:, j) = max(deduct, [], 2);
end

return
end
