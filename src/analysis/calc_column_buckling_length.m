function [lkc, lbc_max, result] = calc_column_buckling_length(Iy, ...
  idmc2m, js, je, idir, wg, lg_end, lnm, lm, lm_bk, Em, mejoint, ...
  nominal_joint, nominal, idmc2nc, options, beta, ilc, col_idstory, ...
  column_bracing, kcUser)
%calc_column_buckling_length - 柱部材の座屈長さを計算する（1方向分）
%
%   [lkc, lbc_max, result] = calc_column_buckling_length(Iy, idmc2m, ...
%     js, je, idir, wg, lg_end, lnm, lm, lm_bk, Em, mejoint, ...
%     nominal_joint, nominal, idmc2nc, options, beta, ilc, ...
%     col_idstory, column_bracing, kcUser) は、
%   構造骨組みにおける柱部材の座屈長さを算出する。柱以外の部材の
%   座屈長さは呼び出し側で求め、本関数は返さない。第3出力を
%   要求した場合だけ、座屈長さ係数と帳票用中間値を返す。
%
%   入力引数:
%     Iy          - 断面2次モーメント [nme×1]
%     idmc2m      - 柱の部材番号 [nmec×1]
%     js          - 部材始端節点番号 [nme×1]
%     je          - 部材終端節点番号 [nme×1]
%     idir        - 座屈長さを求める方向（PRM.X、PRM.Y）
%     wg          - 梁剛比の平面振れ角重み cos2θ [nme×1]
%                   （SS7互換: 水平面内の振れ角のみ考慮）
%     lg_end      - 梁端別の剛比長さ [nme×2]
%     lnm         - 通し部材の構造心間距離 [nme×1]
%     lm          - 端部控除前の部材長（構造心間距離）[nme×1] (mm)
%                   S柱断面算定表の Lb1/Lb2 とH形鋼柱の横座屈長さに使う
%     lm_bk       - 端部控除後の部材長 [nme×1] (mm)
%                   柱の座屈長さ Lk の計算に使う
%     Em          - ヤング係数 [nme×1]
%     mejoint      - 解析要素の接合条件 [nme×2]（始端、終端）
%     nominal_joint - 名目柱の接合条件 [nnmc×2]（柱脚、柱頭）
%     nominal      - 名目部材情報 (struct)
%     idmc2nc     - 部材-名目部材対応表
%     options     - 計算オプション (struct)
%     beta        - ブレース水平力分担率
%     ilc         - 荷重ケースマスク [nlc×1]
%     col_idstory - 柱部材の層番号
%     column_bracing - 柱の補剛点と接続部材番号 (struct)
%       .x, .y      - X・Y方向の内部の補剛点
%       .mca, .mcb  - 柱頭・柱脚に続く柱の部材番号
%       .mga, .mgb  - 柱頭・柱脚の梁の部材番号（方向別）
%     kcUser      - ユーザー指定座屈長さ係数 [nmec×1]
%                   NaN=自動計算、数値=直接入力値
%
%   出力引数:
%     lkc     - 柱セグメントの座屈長さ [nmc×1]
%     lbc_max - 名目柱の最大横補剛間隔（控除前） [nnc×1]。H形鋼柱の
%               横座屈長さに用いる
%     result  - 座屈長さ係数と帳票用中間値 (struct)

% 定数
nnc = size(nominal.column.idmec,1);
BK_MAX_IG_LG = 9999.99e3;  % 梁剛比上限 [mm3]
need_result = nargout == 3;

% ヤング係数比で補正
Iy = Iy.*Em/max(Em);

% 計算の準備
nominal_column = nominal.column;
nc_idmec = nominal_column.idmec;

% 控除前（Lb1/Lb2 とH形鋼柱の横座屈長さ用）と控除後（Lk 用）の
% 横補剛間隔を、前処理で確定した同じ補剛点から求める
if idir == PRM.X
  braced = column_bracing.x;
else
  braced = column_bracing.y;
end
lmc = lm(idmc2m);
lmc_bk = lm_bk(idmc2m);
[lbc_nominal, lbc_nominal_bk] = calc_nominal_lb_column(lmc, lmc_bk, ...
  nominal_column, braced);

% 柱頭、柱脚の順に並べる。名目柱自身は柱脚側の断面を使い、
% 続く柱の剛比は分割時に確定した接続部材の順に合計する。
imb = idmc2m(nc_idmec(:, 1));
gc = Iy(imb)./lnm(imb);
mc = [column_bracing.mca; column_bracing.mcb];
ic = repelem((1:2*nnc)', cellfun(@numel, mc));
mc = reshape([mc{:}], [], 1);
sumIc = [gc; gc] + accumarray(ic, Iy(mc)./lnm(mc), [2*nnc 1]);

% 同じ梁でも、接続する端ごとに剛比長さとピン条件が異なる。
last = sub2ind(size(nc_idmec), (1:nnc)', nominal_column.idsub(:, 2));
ima = idmc2m(nc_idmec(last));
jc = [je(ima); js(imb)];
mg = [column_bracing.mga(:, idir); column_bracing.mgb(:, idir)];
ic = repelem((1:2*nnc)', cellfun(@numel, mg));
mg = reshape([mg{:}], [], 1);
iend = 1 + (je(mg) == jc(ic));
idx = sub2ind(size(lg_end), mg, iend);
gg = wg(mg).*Iy(mg)./lg_end(idx);
gg(mejoint(idx) == PRM.PIN) = 0;
idx = sub2ind(size(mejoint), mg, 3-iend);
ispin_other = mejoint(idx) == PRM.PIN;
gg(ispin_other) = gg(ispin_other)*0.5;
sumIg = accumarray(ic, gg(:), [2*nnc 1]);

% ピン支持または梁剛比が0以下の端は10とする。
G = 10*ones(2*nnc, 1);
ids = [nominal_joint(:, 2); nominal_joint(:, 1)] ~= PRM.PIN ...
  & ~(sumIg <= 0);
G(ids) = sumIc(ids)./sumIg(ids);
Gast = G(1:nnc);
Gbst = G(nnc+1:end);

% 座屈長さ係数の計算
if options.consider_column_buckling_length_factor
  % 自動計算: 2分法で solve → β補正
  kcn = solveK(Gast, Gbst, 1e-3);
  kcn_raw = kcn;
  alpha = options.brace_share_threshold;
  if any(ilc)
    % 各層の最小分担率から、通し柱を構成する全区間の最小値を求める。
    % 部材番号0は区間がないため集計から除く。
    bmin = min(beta(:, ilc), [], 2);
    ids = nc_idmec > 0;
    values = nan(size(nc_idmec));
    values(ids) = bmin(col_idstory(nc_idmec(ids)));
    bmin = min(values, [], 2);
    ids = bmin >= alpha;
    kcn(ids) = 1;
    r = bmin(~ids)/alpha;
    kcn(~ids) = kcn_raw(~ids).*(1-r) + r;
  end
else
  kcn = ones(nnc, 1);
  kcn_raw = kcn;
end

% 直接入力は通し柱の柱脚側の値で自動計算と補正を置き換える。
if ~isempty(kcUser)
  userK = kcUser(nc_idmec(:, 1));
  ids = ~isnan(userK);
  kcn(ids) = userK(ids);
  kcn_raw(ids) = userK(ids);
end

% 座屈長さの組み立て（柱セグメントのみ）
kc = kcn(idmc2nc(:,1));
lbmax = lbc_nominal_bk(idmc2nc(:,1), 3);
lkc = kc.*lbmax;

% 名目柱の最大横補剛間隔（控除前）。H形鋼柱の横座屈長さに用いる
lbc_max = lbc_nominal(:, 3);

if ~need_result
  return
end

% 座屈長さ係数と帳票用中間値
result.kc = kc;
result.kcNominal = kcn(:);
result.IcLc = gc;
result.sumIcTop = sumIc(1:nnc);
result.sumIcBot = sumIc(nnc+1:end);
% 梁剛比の上限は帳票にだけ適用する。
result.sumIgTop = min(sumIg(1:nnc), BK_MAX_IG_LG);
result.sumIgBot = min(sumIg(nnc+1:end), BK_MAX_IG_LG);
result.GA = Gast;
result.GB = Gbst;
result.kcRaw = kcn_raw(:);
result.lbc_nominal = make_lbc_result(lbc_nominal);
result.lbc_nominal_bk = make_lbc_result(lbc_nominal_bk);

return
end

%--------------------------------------------------------------
function result = make_lbc_result(lbc)
%make_lbc_result - 補剛間隔行列をstruct-of-arraysへ変換する
%
%   result = make_lbc_result(lbc) は、is、ie、max、countの列を持つ
%   補剛間隔行列を、同名フィールドを持つ構造体へ変換する。
%
%   入力引数:
%     lbc - 名目柱ごとの補剛間隔と区間数 [nnc×4]
%
%   出力引数:
%     result - 柱脚側、柱頭側、最大の補剛間隔と区間数 (struct)

result.is = lbc(:, 1);
result.ie = lbc(:, 2);
result.max = lbc(:, 3);
result.count = lbc(:, 4);

return
end

%--------------------------------------------------------------
function K = solveK(GA, GB, tol)
%solveK - 2分法で座屈長さ係数を解く
%
%   K = solveK(GA, GB, tol) は、2分法を用いて
%   座屈長さ係数の非線形方程式を解く。
%
%   入力引数:
%     GA  - 柱頭側剛性比配列
%     GB  - 柱脚側剛性比配列
%     tol - 収束判定用許容誤差 (default: 1e-12)
%
%   出力引数:
%     K - 座屈長さ係数配列

if nargin < 3
  tol = 1e-12;
end

epsx = 1e-6;
GA = GA(:);
GB = GB(:);
n = numel(GA);
K = nan(n,1);

maxIter = ceil(log2((pi-2*epsx)/tol)) + 2;

% ベクトル化された係数計算
A = GA .* GB;
B = GA + GB;

% 区間 (0, pi/2) での探索
a1 = epsx;
b1 = pi/2 - epsx;
fa1 = buckling_equation(A, B, a1);
fb1 = buckling_equation(A, B, b1);

% 符号変化がある要素を特定
mask1 = fa1.*fb1 < 0;
if any(mask1)
  x1 = bisect_vectorized(A(mask1), B(mask1), a1, b1, tol, maxIter);
  K(mask1) = pi./x1;
end

% 区間 (pi/2, pi) での探索
remaining = isnan(K);
if any(remaining)
  a2 = pi/2 + epsx;
  b2 = pi - epsx;
  A_rem = A(remaining);
  B_rem = B(remaining);
  fa2 = buckling_equation(A_rem, B_rem, a2);
  fb2 = buckling_equation(A_rem, B_rem, b2);

  mask2 = fa2.*fb2 < 0;
  if any(mask2)
    A_solve = A_rem(mask2);
    B_solve = B_rem(mask2);
    x2 = bisect_vectorized(A_solve, B_solve, a2, b2, tol, maxIter);

    % 元のインデックスに結果を格納
    rem_idx = find(remaining);
    solve_idx = rem_idx(mask2);
    K(solve_idx) = pi./x2;
  end
end

return
end

%--------------------------------------------------------------
function f = buckling_equation(A, B, x)
%buckling_equation - 座屈方程式を評価する
%
%   f = buckling_equation(A, B, x) は、
%   (A.*x.^2 - 36).*tan(x) - 6*B.*x = 0 を評価する。
%
%   入力引数:
%     A - 係数 A = GA.*GB
%     B - 係数 B = GA+GB
%     x - 評価点
%
%   出力引数:
%     f - 方程式の値

f = (A.*x.^2 - 36).*tan(x) - 6*B.*x;

return
end

%--------------------------------------------------------------
function x = bisect_vectorized(A, B, a_init, b_init, tol, maxIter)
%bisect_vectorized - ベクトル化2分法で根を求める
%
%   x = bisect_vectorized(A, B, a_init, b_init,
%   tol, maxIter) は、2分法を用いて複数の座屈長さ
%   係数方程式を同時に解く。
%
%   入力引数:
%     A       - 係数ベクトル A = GA.*GB
%     B       - 係数ベクトル B = GA+GB
%     a_init  - 区間の下限
%     b_init  - 区間の上限
%     tol     - 収束判定用許容誤差
%     maxIter - 最大反復回数
%
%   出力引数:
%     x - 各方程式の根

n = length(A);
x = nan(n, 1);

% 初期化
a = repmat(a_init, n, 1);
b = repmat(b_init, n, 1);
active = true(n, 1);

for k = 1:maxIter
  if ~any(active)
    break
  end

  act_idx = find(active);
  n_active = length(act_idx);

  if n_active == 0
    break
  end

  c_act = 0.5*(a(act_idx) + b(act_idx));
  fc_act = buckling_equation(A(act_idx), B(act_idx), c_act);
  fa_act = buckling_equation(A(act_idx), B(act_idx), a(act_idx));

  % 収束判定
  converged = abs(fc_act) < tol | 0.5*abs(b(act_idx)-a(act_idx)) < tol;

  conv_global_idx = act_idx(converged);
  if any(converged)
    x(conv_global_idx) = c_act(converged);
    active(conv_global_idx) = false;
  end

  not_converged = ~converged;
  if any(not_converged)
    not_conv_global_idx = act_idx(not_converged);
    c_not_conv = c_act(not_converged);
    fc_not_conv = fc_act(not_converged);
    fa_not_conv = fa_act(not_converged);

    left_side = fa_not_conv .* fc_not_conv < 0;

    left_idx = not_conv_global_idx(left_side);
    right_idx = not_conv_global_idx(~left_side);

    b(left_idx) = c_not_conv(left_side);
    a(right_idx) = c_not_conv(~left_side);
  end
end

% 収束しなかった要素に警告
if any(active)
  warning('bisect_vectorized:NoConverge', ...
    'ベクトル化2分法で %d 個の要素が最大反復に到達しました', ...
    sum(active));
end

return
end
