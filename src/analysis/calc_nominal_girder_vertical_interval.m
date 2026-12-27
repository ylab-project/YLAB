function lb_vertical = calc_nominal_girder_vertical_interval( ...
  lmg, idmeg, braced, xc_design)
%calc_nominal_girder_vertical_interval - 名目梁4位置の鉛直補剛区間
%
%   lb_vertical = calc_nominal_girder_vertical_interval(lmg, idmeg,
%     braced, xc_design) は、左端、右端、中央の左右で鉛直方向の
%   補剛区間の長さを求める。中央は内法スパンの中央とする。
%
%   中間に鉛直補剛点がなく、中央が両端から許容差を超えて離れた
%   梁では、4位置とも全長を用いる。中央が補剛点と一致する場合は
%   左右の区間を別々に求め、端部の外側はNaNとする。
%
%   入力引数:
%     lmg       - 分割した梁の部材長 [nmg×1] (mm)
%     idmeg     - 名目梁ごとの部材番号 [nnmg×maxsub]（空欄は0）
%     braced    - 分割位置が鉛直補剛点なら真（名目梁ごとに1行）
%     xc_design - 梁の始端から中央までの距離 [nnmg×1] (mm)
%
%   出力引数:
%     lb_vertical - 鉛直方向の補剛区間の長さ [nnmg×4] (mm)
%                   列順は左端、右端、中央L、中央R

% 部材番号0の長さを0とし、梁が1本でも行ごとに全長を求める。
TOL_POINT = PRM.TOL_LENGTH_MM;
sub_lm = [0; lmg(:)];
lnom = sum(reshape(sub_lm(idmeg + 1), size(idmeg)), 2);
is_full = ~any(braced, 2) & xc_design(:) > TOL_POINT & ...
  xc_design(:) + TOL_POINT < lnom;
lb_vertical = repmat(lnom, 1, 4);

% 中間に補剛点がある梁と、中央を端部とみなす梁は個別に求める。
for inmg = find(~is_full)'
  igs = idmeg(inmg, :);
  igs(igs==0) = [];
  seg_length = lmg(igs);
  seg_length = seg_length(:);

  % 補剛点の軸座標（名目梁始端からの累加位置）
  boundary = cumsum(seg_length(1:end-1));
  is_braced = braced(inmg, 1:numel(boundary));

  bracing = calc_nominal_bracing_intervals(sum(seg_length), ...
    boundary(is_braced(:)), [], false, xc_design(inmg));
  spans = bracing.intervals;
  center = bracing.check_interval;
  lb_vertical(inmg, :) = [spans(1) spans(end) center.left center.right];
end

return
end
