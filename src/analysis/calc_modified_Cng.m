function Cng = calc_modified_Cng(rs, M0, lm, nomgc, idg2m, ...
  is_through_girder, idmeg)
%calc_modified_Cng - 名目梁4検定位置の修正係数Cを算定
%
%   Cng = calc_modified_Cng(rs, M0, lm, nomgc, idg2m,
%   is_through_girder, idmeg) は、名目梁の4検定位置（左端、右端、
%   中央L、中央R）ごとに、その位置が属する座屈区間のC値を算定
%   する。通し梁区間は C=1 のまま据え置く。
%
%   入力引数:
%     rs                - 部材応力 [nme×12×nlc]
%     M0                - 付加曲げモーメント [nme×1]
%     lm                - 部材長 [nme×1]
%     nomgc             - 4検定位置情報構造体
%                         .lb [nng×4] 横補剛間隔
%                         .xc [nng×3] 中央座屈区間の絶対座標
%     idg2m             - 梁→部材インデックス [nmeg×1]
%     is_through_girder - 通し梁フラグ [nmeg×2]
%     idmeg             - 名目梁→sub梁 [nng×nsub]（左詰め、残りは0）
%
%   出力引数:
%     Cng - 名目梁4位置のC [nng×4×nlc]

% 計算の準備
nlc = size(rs, 3);
[nng, nsub] = size(idmeg);
lb = nomgc.lb;
lxc = nomgc.xc;
Cng = ones(nng, 4, nlc);

% 名目梁ごとに分割部材の部材長、付加曲げモーメント、名目梁左端から
% の始端位置を並べる。分割部材のない列は部材長0、始端位置infとする
is_sub = idmeg > 0;
idsub2m = ones(nng, nsub);
idsub2m(is_sub) = idg2m(idmeg(is_sub));
sub_lm = zeros(nng, nsub);
sub_lm(is_sub) = lm(idsub2m(is_sub));
sub_M0 = zeros(nng, nsub);
sub_M0(is_sub) = M0(idsub2m(is_sub), 1);
sub_x0 = [zeros(nng, 1) cumsum(sub_lm(:, 1:end-1), 2)];
sub_x0(~is_sub) = inf;
l = sum(sub_lm, 2);
idlast = (1:nng)' + (sum(is_sub, 2) - 1)*nng;

% 名目梁レベルの通し梁判定（col1:左端, col2:右端, col3/4:中央）
is_thr = [is_through_girder(idmeg(:, 1), 1) ...
  is_through_girder(idmeg(idlast), 2)];
is_thr(:, 3) = is_thr(:, 1) | is_thr(:, 2);
is_thr(:, 4) = is_thr(:, 3);

% 座屈区間の端点座標（名目梁基準）。列は左端、右端、中央L、中央R
xa = [zeros(nng, 1) l-min(lb(:, 2), l) lxc(:, 1) lxc(:, 2)];
xb = [min(lb(:, 1), l) l lxc(:, 2) lxc(:, 3)];
% 中央Rの座屈区間がない名目梁は中央Lと同じ区間とする
is_single = isnan(lxc(:, 3));
xa(is_single, 4) = lxc(is_single, 1);
xb(is_single, 4) = lxc(is_single, 2);

for ilc = 1:nlc
  % 各分割部材の材端モーメント
  sub_Ml = zeros(nng, nsub);
  sub_Mr = zeros(nng, nsub);
  sub_Ml(is_sub) = -rs(idsub2m(is_sub), 5, ilc);
  sub_Mr(is_sub) = rs(idsub2m(is_sub), 11, ilc);

  % 各分割部材の極値からMmax/lmaxを算定
  Mmax = zeros(nng, 1);
  lmax = zeros(nng, 1);
  for k = 1:nsub
    M0k = sub_M0(:, k);
    lk = sub_lm(:, k);
    Mlk = sub_Ml(:, k);
    Mrk = sub_Mr(:, k);
    t = lk.*(4*M0k+Mlk-Mrk)./(8*M0k);
    Mext = abs(4*M0k.*t.^2./lk.^2 + (Mrk-Mlk-4*M0k).*t./lk + Mlk);
    is_ext = is_sub(:, k) & abs(M0k) >= 1e-10 & t > 0 & t < lk ...
      & Mext > Mmax;
    Mmax(is_ext) = Mext(is_ext);
    lmax(is_ext) = sub_x0(is_ext, k) + t(is_ext);
  end

  % 名目部材端部モーメント
  Ml_nom = sub_Ml(:, 1);
  Mr_nom = sub_Mr(idlast);

  % 4位置のC値算定。通し梁区間は対象外
  for jcol = 1:4
    rows = find(~is_thr(:, jcol));
    xa_ = xa(rows, jcol);
    xb_ = xb(rows, jcol);

    % M値の取得。座屈区間の端点が名目梁の端にある場合は名目部材
    % 端部モーメントを使い、それ以外は区分的放物線で直接評価する
    Ma = Ml_nom(rows);
    is_in = ~(abs(xa_) < 1e-10);
    Ma(is_in) = calcMx_pw(xa_(is_in), rows(is_in), sub_x0, sub_lm, ...
      sub_Ml, sub_Mr, sub_M0);
    Mb = Mr_nom(rows);
    is_in = ~(abs(xb_ - l(rows)) < 1e-10);
    Mb(is_in) = calcMx_pw(xb_(is_in), rows(is_in), sub_x0, sub_lm, ...
      sub_Ml, sub_Mr, sub_M0);

    % 対称変形モードの区間はC=1のままとする
    is_sym = xa_ < lmax(rows) & lmax(rows) < xb_ & max(abs(Ma), ...
      abs(Mb)) < Mmax(rows);

    % 逆称変形モード。座屈区間の端部の曲げモーメントからCを求める
    Cng(rows(~is_sym), jcol, ilc) = calc_modified_C_ends( ...
      Ma(~is_sym), Mb(~is_sym));
  end
end

return
end

%------------------------------------------------------------------
function Mx = calcMx_pw(x, rows, sub_x0, sub_lm, sub_Ml, sub_Mr, sub_M0)
%calcMx_pw - 区分的放物線でM(x)を評価
%
%   Mx = calcMx_pw(x, rows, sub_x0, sub_lm, sub_Ml, sub_Mr, sub_M0) は、
%   名目梁左端からの位置xが属する分割部材を求め、その部材の材端
%   モーメントと付加曲げモーメントから位置xの曲げモーメントを返す。
%
%   入力引数:
%     x      - 名目梁左端からの位置 [n×1]
%     rows   - xに対応する名目梁の行番号 [n×1]
%     sub_x0 - 分割部材の始端位置 [nng×nsub]（部材のない列はinf）
%     sub_lm - 分割部材の部材長 [nng×nsub]
%     sub_Ml - 分割部材の左端モーメント [nng×nsub]
%     sub_Mr - 分割部材の右端モーメント [nng×nsub]
%     sub_M0 - 分割部材の付加曲げモーメント [nng×nsub]
%
%   出力引数:
%     Mx - 位置xの曲げモーメント [n×1]

x = x(:);
rows = rows(:);

% 始端位置がx以下の分割部材のうち最も右のものを選ぶ
ksub = sum(sub_x0(rows, :) <= x, 2);
id = rows + (ksub - 1)*size(sub_x0, 1);
t = x - sub_x0(id);
lk = sub_lm(id);
Mlk = sub_Ml(id);
Mrk = sub_Mr(id);
M0k = sub_M0(id);
Mx = 4*M0k.*t.^2./lk.^2 + (Mrk - Mlk - 4*M0k).*t./lk + Mlk;

return
end
