function floor_height = countup_column_floor_height(com)
%countup_column_floor_height - 層間変形角に使う柱ごとの階高を求める
%
%   floor_height = countup_column_floor_height(com) は、標準階高に
%   節点上下移動と梁のレベル調整を加え、柱ごとにX・Y方向の階高を返す。
%   柱を分割する前に、柱脚と柱頭の梁のレベルを方向別に平均する。
%
%   入力引数:
%     com - 分割前の柱の端点、柱端の梁、節点、標準階高を持つ共通データ
%
%   出力引数:
%     floor_height - 分割前の各柱のX・Y方向の階高 [nmc×2] (mm)

% 共通配列
column = com.member.column;
idmc2n1 = column.idnode1;
idmc2n2 = column.idnode2;
floor_standard_height = com.floor.standard_height;
idn2z = com.node.idz;
dz = com.node.dz;
glv = com.member.girder.level;

% 柱脚・柱頭に取り付く梁のレベルの平均。列はX・Y方向とする。
mean_glv1 = [calc_girder_level_mean(column.idmeg_face1x, glv) ...
  calc_girder_level_mean(column.idmeg_face1y, glv)];
mean_glv2 = [calc_girder_level_mean(column.idmeg_face2x, glv) ...
  calc_girder_level_mean(column.idmeg_face2y, glv)];

% 各柱位置での階高計算
floor_height = zeros(com.nmec, 2);
for ic = 1:com.nmec
  % 標準階高の合計に節点上下移動分と梁のレベル調整分を加える。
  % 柱脚の梁が上がると階高は縮む。
  in1 = idmc2n1(ic); ifl1 = idn2z(in1);
  in2 = idmc2n2(ic); ifl2 = idn2z(in2)-1;
  floor_height(ic,:) = sum(floor_standard_height(ifl1:ifl2)) ...
    -dz(in1)+dz(in2)-mean_glv1(ic,:)+mean_glv2(ic,:);
end

return
end


function mean_level = calc_girder_level_mean(idmeg, glv)
%calc_girder_level_mean - 柱端に取り付く梁のレベルの平均を求める
%
%   mean_level = calc_girder_level_mean(idmeg, glv) は、柱端ごとに
%   取り付く梁のレベルを平均する。梁がない柱端は0とする。
%
%   入力引数:
%     idmeg - 柱端に取り付く梁の部材番号 [nmc×接続数]。0は梁なし
%     glv   - 梁のレベル [nmeg×1] (mm)
%
%   出力引数:
%     mean_level - 梁のレベルの平均 [nmc×1] (mm)

% 梁なしの欄を0として合計し、取り付く梁の本数で割る。
glv0 = [0; glv];
level = reshape(glv0(idmeg + 1), size(idmeg));
mean_level = sum(level, 2) ./ max(sum(idmeg > 0, 2), 1);

return
end
