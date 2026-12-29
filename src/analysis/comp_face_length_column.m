function [lfcolumnx, lfcolumny] = comp_face_length_column(secdim, stdh, ...
  column_idz, girder_level, stype, idmc2mf1x, idmc2mf2x, idmc2mf1y, ...
  idmc2mf2y, idmg2sg, idsg2s, gcxl, cz_std)
%comp_face_length_column - 柱のフェイス長を計算
%
%   [lfcolumnx, lfcolumny] = comp_face_length_column(secdim, stdh,
%     column_idz, girder_level, stype, idmc2mf1x, idmc2mf2x, idmc2mf1y,
%     idmc2mf2y, idmg2sg, idsg2s, gcxl, cz_std) は、柱の梁フェイス位置
%   までの長さをX/Y方向別・柱脚柱頭別に計算します。斜め柱の場合は
%   通り心ベースで柱軸方向に投影補正します。
%
%   入力引数:
%     secdim       - 断面寸法行列 [nsec×4]
%     stdh         - 階高配列 [nstory×1]
%     column_idz   - 柱のZ座標範囲 [nmc×2]（列1:下端, 列2:上端）
%     girder_level - 梁レベル配列 [nmg×1]
%     stype        - 断面タイプ配列 [nsec×1]
%     idmc2mf1x    - 柱脚側X方向梁ID配列 [nmc×*]
%     idmc2mf2x    - 柱頭側X方向梁ID配列 [nmc×*]
%     idmc2mf1y    - 柱脚側Y方向梁ID配列 [nmc×*]
%     idmc2mf2y    - 柱頭側Y方向梁ID配列 [nmc×*]
%     idmg2sg      - 梁ID→梁断面IDマッピング [nmg×1]
%     idsg2s       - 梁断面ID→全断面IDマッピング [nsecg×1]
%     gcxl         - 梁の局所X方向余弦 [nmg×3]
%     cz_std       - 通り心ベース方向余弦Z成分 = cos(θ) [nmc×1]
%                    θは柱軸（通り心）と鉛直線のなす角度
%
%   出力引数:
%     lfcolumnx - X方向柱フェイス長 [nmc×2]（列1:柱脚側, 列2:柱頭側）
%     lfcolumny - Y方向柱フェイス長 [nmc×2]（列1:柱脚側, 列2:柱頭側）
%
%   備考:
%     - 柱頭側はSS7仕様に従い、梁断面タイプ別に梁せいを参照
%       （S梁: 列1、RC梁: 列2）し、梁の方向余弦Z成分で補正する。
%     - 負値は0に丸める。
%
%   参考:
%     calc_rigid_zone_column, comp_face_length_girder, update_geometry

% 定数
nmc = size(idmc2mf1x,1);
nstory = size(stdh,1);

% 計算の準備
lfcolumnx = zeros(nmc,2);
lfcolumny = zeros(nmc,2);
proj_all = column_axial_projection(cz_std);

% 梁ごとに鉛直方向のせいを一度だけ求める。
idsec = idsg2s(idmg2sg);
H = calc_girder_section_depth(secdim, stype(idsec), idsec);
H = calc_girder_vertical_depth_projection(H, gcxl);
idmg = {idmc2mf1x, idmc2mf1y; idmc2mf2x, idmc2mf2y};
for ij = 1:2
  % 最上階より上の節点と接続梁のない端部は0のままにする。
  rows = find(column_idz(:, ij) <= nstory);
  dh = stdh(column_idz(rows, ij));
  for idir = 1:2
    mg = idmg{ij, idir}(rows, :);
    ids = find(mg(:) > 0);
    if isempty(ids)
      continue
    end
    [ic, ~] = ind2sub(size(mg), ids);
    mg = reshape(mg(ids), [], 1);
    if ij == 1
      gldh = -dh(ic) + girder_level(mg);
    else
      gldh = dh(ic) + H(mg) - girder_level(mg);
    end
    % 同じ柱端に複数の梁が取り付く場合は最大値を柱軸に投影する。
    gldh = accumarray(ic, max(gldh, 0), [numel(rows) 1], @max, 0);
    if idir == PRM.X
      lfcolumnx(rows, ij) = gldh .* proj_all(rows);
    else
      lfcolumny(rows, ij) = gldh .* proj_all(rows);
    end
  end
end

return
end
