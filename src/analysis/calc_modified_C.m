function C = calc_modified_C(rs, M0, lm, lb, lxc, idg2m, ...
  is_through_girder, idmeg)
%calc_modified_C - 修正係数Cの算定
%
%   C = calc_modified_C(rs, M0, lm, lb, lxc, idg2m, is_through_girder,
%   idmeg) は、名目梁単位で横補剛区間3区画（左端・右端・中央）の
%   修正係数Cを算定する。通し梁区間は計算対象外とし、C=1のまま
%   据え置く。
%
%   入力引数:
%     rs                - 部材端応力 [nme×12×nlc]
%     M0                - 付加曲げモーメント [nme×1]
%     lm                - 部材長 [nme×1]
%     lb                - 横補剛間隔 [nng×2]
%     lxc               - 中央座屈区間端点座標 [nng×2]
%     idg2m             - 梁→部材インデックス [nmeg×1]
%     is_through_girder - 通し梁フラグ [nmeg×2]
%     idmeg             - 名目梁→sub梁 [nng×nsub]（左詰め、残りは0）
%
%   出力引数:
%     C - 修正係数C [nmeg×3×nlc]

% 計算の準備
nlc = size(rs, 3);
nmeg = size(is_through_girder, 1);
[nng, nsub] = size(idmeg);
C = ones(nmeg, 3, nlc);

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

% 名目梁レベルの通し梁判定（左端、右端、中央）
is_thr = [is_through_girder(idmeg(:, 1), 1) ...
  is_through_girder(idmeg(idlast), 2)];
is_thr(:, 3) = is_thr(:, 1) | is_thr(:, 2);

% 横補剛区間（名目部材単位）の両端位置。列は左端、右端、中央の順
lb1 = min(lb(:, 1), l);
lb2 = min(lb(:, 2), l);
xa = [zeros(nng, 1) l-lb2 lxc(:, 1)];
xb = [lb1 l lxc(:, 2)];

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
    t = lk.*(4*M0k + Mlk - Mrk)./(8*M0k);
    Mext = abs(4*M0k.*t.^2./lk.^2 + (Mrk - Mlk - 4*M0k).*t./lk + Mlk);
    is_ext = is_sub(:, k) & abs(M0k) >= 1e-10 & t > 0 & t < lk ...
      & Mext > Mmax;
    Mmax(is_ext) = Mext(is_ext);
    lmax(is_ext) = sub_x0(is_ext, k) + t(is_ext);
  end

  % 名目部材端部モーメント
  Ml_nom = sub_Ml(:, 1);
  Mr_nom = sub_Mr(idlast);

  % 3区間（左端、右端、中央）のC値算定。通し梁区間は対象外
  for j = 1:3
    rows = find(~is_thr(:, j));
    switch j
      case 1
        Ma = Ml_nom(rows);
        Mb = calcMx_pw(xb(rows, j), rows, sub_x0, sub_lm, sub_Ml, ...
          sub_Mr, sub_M0);
      case 2
        Ma = calcMx_pw(xa(rows, j), rows, sub_x0, sub_lm, sub_Ml, ...
          sub_Mr, sub_M0);
        Mb = Mr_nom(rows);
      case 3
        Ma = calcMx_pw(xa(rows, j), rows, sub_x0, sub_lm, sub_Ml, ...
          sub_Mr, sub_M0);
        Mb = calcMx_pw(xb(rows, j), rows, sub_x0, sub_lm, sub_Ml, ...
          sub_Mr, sub_M0);
    end

    % 対称変形モードの区間はC=1のままとする
    is_sym = xa(rows, j) < lmax(rows) & lmax(rows) < xb(rows, j) ...
      & max(abs(Ma), abs(Mb)) < Mmax(rows);
    rows = rows(~is_sym);

    % 逆称変形モード。区間端部の曲げモーメントからCを求める
    Cval = calc_modified_C_ends(Ma(~is_sym), Mb(~is_sym));

    % 全分割部材に同じC値を設定
    for k = 1:nsub
      is_k = is_sub(rows, k);
      C(idmeg(rows(is_k), k), j, ilc) = Cval(is_k);
    end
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
