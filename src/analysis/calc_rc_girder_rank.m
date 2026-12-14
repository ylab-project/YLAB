function rank = calc_rc_girder_rank(com, rs0, factor)
%calc_rc_girder_rank - 一次応力からRC基礎梁の部材種別を推定する
%
%   rank = calc_rc_girder_rank(com, rs0, factor) は、名目梁の両端について
%   長期せん断力に地震時せん断力の倍率を掛けた値を加え、曲げ破壊を
%   仮定したせん断応力度比の最大値から種別を求める。
%
%   入力引数:
%     com - 梁の配置、断面、材料と倍率の適用階
%     rs0 - 基本荷重の部材端応力 [nme×12×nlc]（せん断力はN）
%     factor - 一次解析から求めた階別の倍率 [nfl×4]
%
%   出力引数:
%     rank - 名目梁の種別 [nng×1]。推定できない梁は0

idmeg = com.nominal.girder.idmeg;
rank = zeros(size(idmeg, 1), 1);
sec = com.section.girder;
if ~isfield(sec, 'j')
  return
end
lt = find_ilc_long_term(com.loadcase);
if lt == 0
  return
end
% 断面ごとの有効条件と4方向の倍率を先に求める。
ids = find(isfinite(sec.j) & sec.idfloor_factor > 0);
if isempty(ids)
  return
end
alfa = nan(numel(sec.j), 4);
ifl = sec.idfloor_factor(ids);
alfa(ids, :) = factor(ifl, :);
girder = com.member.girder;
% 構面内の正負両方向が必要。直交構面の倍率は判定に使わない。
valid = isfinite(alfa(girder.idsecg, :));
valid = (girder.isxdir | girder.isydir) ...
  & (~girder.isxdir | all(valid(:, 1:2), 2)) ...
  & (~girder.isydir | all(valid(:, 3:4), 2));
if ~any(valid)
  return
end
dirs = [PRM.EXP PRM.EXN PRM.EYP PRM.EYN];
[is_eq, idir] = ismember(com.loadcase.dir, dirs);
lc = find(is_eq);
% 各部材の実断面と加力方向で両端の比を求める。45度では両方向を使う。
ig = find(valid);
is = girder.idsecg(ig);
fc = reshape(com.material.F(sec.idmaterial(is)), [], 1);
bjfc = sec.dimension(is, 1) .* sec.j(is) .* fc;
ratio = -inf(numel(girder.idme), 2);
for j = reshape(lc, 1, [])
  d = idir(j);
  use = (d <= 2 & girder.isxdir(ig)) | (d > 2 & girder.isydir(ig));
  if ~any(use)
    continue
  end
  im = girder.idme(ig(use));
  q = rs0(im, [3 9], lt) + alfa(is(use), d) .* rs0(im, [3 9], j);
  ratio(ig(use), :) = max(ratio(ig(use), :), abs(q) ./ bjfc(use));
end
for ing = 1:size(idmeg, 1)
  ig = nonzeros(idmeg(ing, :));
  if isempty(ig) || ~all(valid(ig))
    continue
  end
  % 分割梁は全区間で推定条件を確認し、外側のi端・j端で種別を決める。
  r = max(ratio(ig(1), 1), ratio(ig(end), 2));
  if r >= 0
    rank(ing) = PRM.MEMBER_RANK_FA ...
      + (r > PRM.RC_GIRDER_RANK_FA_MAX_RATIO) ...
      + (r > PRM.RC_GIRDER_RANK_FB_MAX_RATIO);
  end
end

return
end
