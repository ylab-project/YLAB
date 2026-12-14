function lrgirder = calc_rigid_zone_girder(mgstype, sdimgm, secdim, ...
  stype, Df_member, cxl, idsup2n, member)
%calc_rigid_zone_girder - 梁の剛域長を計算
%
%   lrgirder = calc_rigid_zone_girder(mgstype, sdimgm, secdim, stype, ...
%     Df_member, cxl, idsup2n, member) は、SS7計算編3.3.1・3.3.2に
%   基づいて梁の剛域長を計算する。梁端に取り付くRC柱と、支点のある
%   梁端の柱脚断面の基礎柱について、柱の回転に合わせて柱面までの
%   水平距離を求める。RC梁は最も近い柱面を梁材軸方向へ換算してから
%   α×梁せいを引き、S梁は最も遠いコンクリート面までとする。
%
%   入力引数:
%     mgstype   - 梁断面タイプ [nmg×1]
%     sdimgm    - 梁断面寸法 [nmg×4]
%     secdim    - 断面寸法 [nsec×ncol] (mm)
%     stype     - 断面タイプ [nsec×1]
%     Df_member - 柱脚断面の基礎柱の幅 [nme×1] (mm)
%     cxl       - 梁軸方向余弦 [nmg×3]
%     idsup2n   - 支点節点ID [nsup×1]
%     member    - 梁端の接続柱、柱の断面と回転角
%
%   出力引数:
%     lrgirder - 梁剛域長 [nmg×2] (mm)
%                (1列目:左端、2列目:右端)

% 定数
alfa = 0.25;

mc = member.column;
mg = member.girder;
idmc2s = member.property.idsec(mc.idme);
% RC柱は実寸法の柱面を用い、RC柱以外の柱の外形は剛域に用いない。
Dc_col = calc_column_outer_size(secdim(idmc2s, :), stype(idmc2s), 1);
Dc_col(stype(idmc2s) ~= PRM.RCRS, :) = 0;
outer_size = [0 0; Dc_col];
Df = [0; Df_member(mc.idme)];
angle = [0; mc.angle];
idmg2n = [mg.idnode1 mg.idnode2];
idmec = {mg.idmec1, mg.idmec2};
is_rc_girder = mgstype == PRM.RCRS;
lrgirder = zeros(size(idmg2n));
for j = 1:2
  ic = idmec{j} + 1;
  % RC柱の柱面と、支点のある梁端の基礎柱の面を別の候補として並べる。
  D = reshape(Df(ic), size(ic)) .* ismember(idmg2n(:, j), idsup2n);
  Dx = [reshape(outer_size(ic, 1), size(ic)) D];
  Dy = [reshape(outer_size(ic, 2), size(ic)) D];
  an = reshape(angle(ic), size(ic));
  [~, horizontal, axis_factor] = calc_girder_face_deduct(Dx, Dy, cxl, ...
    [an an]);
  % S梁は最も遠いコンクリート面までとする（柱面のない候補は0）。
  lrgirder(:, j) = max(horizontal, [], 2);
  % RC梁は最も近い柱面を梁材軸方向へ換算し、α×梁せいを引く。
  has_face = Dx > 0;
  horizontal(~has_face) = inf;
  rc_face = min(horizontal, [], 2) .* axis_factor - alfa * sdimgm(:, 2);
  ids = is_rc_girder & any(has_face, 2);
  lrgirder(ids, j) = rc_face(ids);
end

% 負値は0に
lrgirder(lrgirder < 0) = 0;

return
end
