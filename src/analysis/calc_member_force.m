function [rs, Mc] = calc_member_force(dvec, M0, ar, A, Asy, Asz, ...
  Iy, Iz, JJ, Em, Gm, lm, lrxm, lrym, lrnm, flag, cxl, cyl, ...
  member_property, node, joint, br_stif, hstiff_type)
%calc_member_force - 全荷重ケースの部材応力を求める
%
%   [rs, Mc] = calc_member_force(dvec, M0, ar, A, Asy, Asz, Iy, Iz,
%     JJ, Em, Gm, lm, lrxm, lrym, lrnm, flag, cxl, cyl, member_property,
%     node, joint, br_stif, hstiff_type) は、変位の各列に対応する
%   荷重ケースの部材端応力と部材中央の曲げモーメントを求める。
%   ブレースは荷重ケースごとにトラス変換で軸力を求める。
%
%   入力引数:
%     dvec   - 変位ベクトル [ndf×nlc]
%     M0     - 固定端モーメント [nme×nlc]
%     ar     - 固定端力 [nme×12×nlc]
%     A      - 断面積 [nme×1]
%     Asy    - せん断断面積Y [nme×1]
%     Asz    - せん断断面積Z [nme×1]
%     Iy     - 断面二次モーメントY [nme×1]
%     Iz     - 断面二次モーメントZ [nme×1]
%     JJ     - ねじり定数 [nme×1]
%     Em     - ヤング係数 [nme×1]
%     Gm     - せん断弾性係数 [nme×1]
%     lm     - 部材長 [nme×1]
%     lrxm   - 曲げ用剛域長X [nme×2]
%     lrym   - 曲げ用剛域長Y [nme×2]
%     lrnm   - 材軸方向剛域長 [nme×2]
%     flag   - 剛性行列計算フラグ
%     cxl,cyl - 部材座標系の方向余弦
%     member_property - 部材プロパティ構造体
%     node     - 節点構造体
%     joint    - 両端の回転剛性 [nme×4] (N.mm/rad)
%     br_stif  - ブレース剛性構造体配列（空可）
%     hstiff_type - 梁水平面内変形の考慮（PRM.GIRDER_HSTIFF_*）
%
%   出力引数:
%     rs   - 部材端応力 [nme×12×nlc]
%     Mc   - 部材中央の曲げモーメント [nme×nlc]
%
%   備考:
%     - 応力側は剛性側（stif_sys_matrix）と異なり微小化せず完全 0 を
%       許容する（ZERO で梁 Iz=0、factor_J(im)=0 で J=0）。
%     - factor_J は member_property.factor_J から取得。

% 共通配列
idme2j1 = member_property.idnode1;
idme2j2 = member_property.idnode2;
xr = node.xr;
yr = node.yr;
idnode2jf = node.dof;
mtype = member_property.type;

% 共通定数
nme = size(member_property,1);
nlc = size(dvec, 2);

% ブレース除外対象の構築
if ~isempty(br_stif)
  br_im = [br_stif(:).im];
  targetset = setdiff(1:nme, br_im);
else
  targetset = 1:nme;
end

% 計算準備
xr_ = [xr(idme2j1) xr(idme2j2)];
yr_ = [yr(idme2j1) yr(idme2j2)];
czl = cross(cxl, cyl, 2);
rs = zeros(nme, 12, nlc);
Mc = zeros(nme, nlc);

% Iz/Asy/J 係数の事前展開（応力側は微小化せず完全 0 を許容）
% 梁水平面内変形の考慮: ZERO は Iz 寄与 0、ACTUAL は原断面のまま、
% RIGID は剛性側と同じ Iz=Iy×1000・Asy 大値化で整合をとる。柱: 1
Iz_fac = ones(nme, 1);
Asy_fac = ones(nme, 1);
isg = mtype == PRM.GIRDER;
switch hstiff_type
  case PRM.GIRDER_HSTIFF_ZERO
    Iz_fac(isg) = 0;
  case PRM.GIRDER_HSTIFF_ACTUAL
    % 原断面の剛性（係数1のまま）
  case PRM.GIRDER_HSTIFF_RIGID
    Iz_fac(isg) = 1000*Iy(isg)./max(Iz(isg), eps);
    Asy_fac(isg) = 1e6;
  otherwise
    error('梁水平面内変形の考慮の指定が不正です: %g', hstiff_type);
end
J_fac = member_property.factor_J;

for im = targetset(:)'
  lrxi = lrxm(im, :);
  lryi = lrym(im, :);
  lrni = lrnm(im, :);
  li = lm(im);
  t_local = [cxl(im, :); cyl(im, :); czl(im, :)];
  Ai = A(im); Asyi = Asy(im) * Asy_fac(im); Aszi = Asz(im);
  Iyi = Iy(im);
  Izi = Iz(im) * Iz_fac(im);
  Ji = JJ(im) * J_fac(im);
  Ei = Em(im); Gi = Gm(im);
  jointi = joint(im, :);

  ke = stif_beam_matrix(li, Ai, Asyi, Aszi, Iyi, Izi, Ji, Ei, Gi, ...
    lrxi, lryi, lrni, jointi, flag);

  % 剛域を考慮した座標変換（柱は回転断面基底の面で適用）
  if any([lrxi lryi] > 0)
    tr = calc_rigid_zone_transform(lrxi, lryi, cxl(im,:), ...
      cyl(im,:), czl(im,:), mtype(im)==PRM.COLUMN);
    ke = tr' * ke * tr;
  end

  % 部材ごとに全荷重ケースの変位を列に並べて変換する。
  tg = calc_diaphragm_matrix(xr_(im,:), yr_(im,:));
  ndi = [idnode2jf(idme2j1(im), :), idnode2jf(idme2j2(im), :)];
  dg = tg * dvec(ndi, :);
  % 両端の並進と回転を3成分ずつ部材座標系に移す。
  dt = reshape(t_local * reshape(dg, 3, []), 12, nlc);
  ar_loc = reshape(ar(im, :, :), 12, nlc);
  arm = ke * dt + ar_loc;
  rs(im, :, :) = reshape(arm, 1, 12, nlc);
  Mc(im, :) = M0(im, :) + (arm(5, :) - arm(11, :)) / 2;
end

% 全ブレース: トラス変換行列で軸力を計算
nbr = length(br_stif);
for idx = 1:nbr
  im = br_stif(idx).im;
  tt_ = br_stif(idx).tt;
  kn_ = br_stif(idx).kn;
  ndi_ = br_stif(idx).ndi;
  for ilc = 1:nlc
    d_ = tt_ * dvec(ndi_, ilc);
    N = kn_ * (d_(2) - d_(1));
    rs(im, 1, ilc) = -N;
    rs(im, 7, ilc) = N;
    Mc(im, ilc) = M0(im, ilc);
  end
end

return
end
