function [lrcolumnx, lrcolumny] = calc_rigid_zone_column(secdim, stdh, ...
  mglevel, mgstype, idmc2mf1x, idmc2mf2x, idmc2mf1y, idmc2mf2y, ...
  idmc2st, idmg2sg, idsg2s, mcstype, idmc2s, cz_std)
%calc_rigid_zone_column - 柱の剛域長を計算
%
%   [lrcolumnx, lrcolumny] = calc_rigid_zone_column(secdim, stdh,
%     mglevel, mgstype, idmc2mf1x, idmc2mf2x, idmc2mf1y, idmc2mf2y,
%     idmc2st, idmg2sg, idsg2s, mcstype, idmc2s, cz_std) は、柱の
%   剛域長を計算します。SS7仕様書3.3.1(RC造)と3.3.2(S造)に準拠します。
%
%   入力引数:
%     secdim    - 断面寸法行列 [nsec×4]
%                 列1-2: 名目寸法(H,B)、列3-4: 実寸法(D,W)
%     stdh      - 階高配列 [nst×1]
%     mglevel   - 梁レベル配列 [nmg×1]
%     mgstype   - 梁断面タイプ配列 [nmg×1]
%     idmc2mf1x - 柱脚側X方向梁ID配列 [nmc×*]
%     idmc2mf2x - 柱頭側X方向梁ID配列 [nmc×*]
%     idmc2mf1y - 柱脚側Y方向梁ID配列 [nmc×*]
%     idmc2mf2y - 柱頭側Y方向梁ID配列 [nmc×*]
%     idmc2st   - 柱階ID配列 [nmc×1]
%     idmg2sg   - 梁ID→梁断面IDマッピング [nmg×1]
%     idsg2s    - 梁断面ID→全断面IDマッピング [nsecg×1]
%     mcstype   - 柱断面タイプ配列 [nmc×1]
%     idmc2s    - 柱断面ID配列 [nmc×1]
%     cz_std    - 通り心ベース方向余弦Z成分 = cos(θ) [nmc×1]
%                 θは柱軸（通り心）と鉛直線のなす角度
%
%   出力引数:
%     lrcolumnx - X方向柱剛域長 [nmc×2]
%                 列1: 柱脚側、列2: 柱頭側
%     lrcolumny - Y方向柱剛域長 [nmc×2]
%                 列1: 柱脚側、列2: 柱頭側
%
%   備考:
%     - RC柱: 剛域長 = 梁せい - 階高差 - 0.25×柱寸法
%     - S柱: RC梁が取り付く場合、剛域長 = 梁せい - 階高差（フェイスまで）
%     - S柱にS梁のみの場合: 剛域なし
%     - 斜め柱の場合、剛域長を柱軸方向に投影補正する（通り心ベース）
%
%   参考:
%     calc_rigid_zone_girder, update_geometry

% 定数
nmc = size(idmc2mf1x,1);

% 計算の準備
lrcolumnx = zeros(nmc,2);
lrcolumny = zeros(nmc,2);
proj_all = column_axial_projection(cz_std);

% RC梁だけが柱の剛域に寄与する。RC柱ではX方向に柱せい、
% Y方向に柱幅の1/4を控除する。
idmg = {idmc2mf1x, idmc2mf1y; idmc2mf2x, idmc2mf2y};
H = calc_girder_section_depth(secdim, mgstype, idsg2s(idmg2sg));
deduct = (0.25*(mcstype(:) == PRM.RCRS)).*secdim(idmc2s, 1:2);
for ij = 1:2
  dh = -stdh(idmc2st+ij-2);
  for idir = 1:2
    mg = idmg{ij, idir};
    ids = find(mg(:) > 0);
    ids = ids(mgstype(mg(ids)) == PRM.RCRS);
    if isempty(ids)
      continue
    end
    [ic, ~] = ind2sub(size(mg), ids);
    img = reshape(mg(ids), [], 1);
    if ij == 1
      r = dh(ic) + mglevel(img);
    else
      r = H(img) - dh(ic) + mglevel(img);
    end
    % 柱端ごとに最長の剛域を求め、傾斜柱の柱軸に投影する。
    r = max(0, r(:) - deduct(ic, idir));
    r = accumarray(ic(:), r, [nmc 1], @max, 0) .* proj_all;
    if idir == PRM.X
      lrcolumnx(:, ij) = r;
    else
      lrcolumny(:, ij) = r;
    end
  end
end

return
end
