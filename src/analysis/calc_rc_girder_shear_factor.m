function alfa = calc_rc_girder_shear_factor(com, ifl, msprop, vix, viy, ...
  node, cxl, brace_in_story, Qm, drift_angle)
%calc_rc_girder_shear_factor - 面積等価でRC基礎梁の応力倍率を求める
%
%   alfa = calc_rc_girder_shear_factor(com, ifl, msprop, vix, viy, ...
%     node, cxl, brace_in_story, Qm, drift_angle) は、最大層間変形角が
%   1/10に達するまでの層せん断力と層間変位の関係を部材ごとの
%   完全弾塑性で近似する。同じ初期剛性と面積を持つ完全弾塑性の
%   降伏せん断力を一次解析の層せん断力で割る。
%
%   入力引数:
%     com - 階、荷重ケースと部材配置
%     ifl - 倍率を自動計算する階番号 [n×1]
%     msprop - 部材の断面性能と基準強度（N、mm）
%     vix, viy - 軸力による柱曲げ耐力の低下率 [nmec×2]（正、負）
%     node - 解析節点の座標（mm）
%     cxl - 部材軸の方向余弦 [nme×3]
%     brace_in_story - 名目ブレースが跨ぐ階 [nnb×nstory]
%     Qm - 加力方向の部材負担水平力 [nme×nlc]（N）
%     drift_angle - 各階の最大層間変形角 [評価階数×nlc]
%
%   出力引数:
%     alfa - 階別の倍率 [n×4]（EX+、EX-、EY+、EY-、推定不可はNaN）

alfa = nan(numel(ifl), 4);
if isempty(drift_angle)
  return
end

% 変位が一次解析の何倍で最初の階が1/10に達するかを方向別に求める。
angle = max(abs(drift_angle), [], 1);
dirs = [PRM.EXP PRM.EXN PRM.EYP PRM.EYN];
[is_eq, lc] = ismember(dirs, com.loadcase.dir);
mc = com.member.column;
nc = com.nominal.column;
mp = com.member.property;
for i = 1:numel(ifl)
  ist = com.floor.idstory(ifl(i));
  % 階を横切る区間の一次水平力と名目柱の両端の耐力を対応させる。
  ids = find(any(mp.idfloor(mc.idme, :) == ifl(i), 2));
  [inc, idx] = unique(mc.idnominal(ids, 1));
  idc = mc.idme(ids(idx));
  ic_base = nc.idmec(inc, 1);
  ic_top = nc.idmec(sub2ind(size(nc.idmec), inc, nc.idsub(inc, 2)));
  h = node.z(mc.idnode2(ic_top)) - node.z(mc.idnode1(ic_base));
  idmec = [ic_base ic_top];
  ib = com.nominal.brace.idmeb(brace_in_story(:, ist), :);
  im = com.member.brace.idme(nonzeros(ib));

  % 柱梁耐力比と同じ1.1Fと軸力低下率を使う。ピン端の曲げは0。
  m = zeros(numel(inc), 4);
  for k = 1:2
    ic = idmec(:, k);
    id = mc.idme(ic);
    mp_x = msprop.Zpy(id) .* vix(ic, :);
    mp_y = msprop.Zpz(id) .* viy(ic, :);
    moment = 1.1 * msprop.F(id) .* [mp_x mp_y];
    % 耐力が不明な端は判定せず、ピン端の曲げだけを0とする。
    moment(moment <= 0) = nan;
    moment(nc.joint(inc, [k k k+2 k+2]) == PRM.PIN) = 0;
    m = m + moment;
  end
  qc = m ./ h;
  for d = find(is_eq)
    j = lc(d);
    if ~isfinite(angle(j)) || angle(j) <= 0
      continue
    end
    delta = PRM.RC_GIRDER_DRIFT_LIMIT / angle(j);
    idir = ceil(d / 2);
    id = im(Qm(im, j) ~= 0 & cxl(im, idir) ~= 0);
    qb = 1.1 * msprop.F(id) .* msprop.A(id) .* abs(cxl(id, idir));

    % 一次水平力の符号を保つ。逆向きの負担分は層の面積から差し引く。
    q = [Qm(idc, j); Qm(id, j)];
    qu = [qc(:, d); qb];
    use = q ~= 0;
    q = q(use);
    qu = qu(use);
    if sum(q) == 0 || any(~isfinite(qu) | qu <= 0)
      continue
    end
    % 横軸を終点の層間変位で割る。rは各部材が降伏する位置で、
    % 未降伏なら1。三角形と長方形の面積の和を弾性三角形で割る。
    r = min(qu ./ abs(q) / delta, 1);
    ratio = sum(q .* (r .* (2 - r))) / sum(q);
    % 等価降伏点の位置をxとするとx(2-x)=ratio。小さい根を使う。
    % 桁落ちを避け、1-sqrt(1-ratio)を有理化して一次変位比に戻す。
    if ratio > 0 && ratio <= 1
      alfa(i, d) = delta * ratio / (1 + sqrt(1 - ratio));
    end
  end
end

return
end
