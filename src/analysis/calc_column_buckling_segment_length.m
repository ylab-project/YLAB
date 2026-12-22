function lmc_bk = calc_column_buckling_segment_length( ...
  nominal_column, lmc, column_rigid_zone, idsplit)
%calc_column_buckling_segment_length - 柱座屈用部材長を算出
%
%   lmc_bk = calc_column_buckling_segment_length(
%     nominal_column, lmc, column_rigid_zone, idsplit) は、
%   柱の構造心間距離から柱脚と柱頭の剛域長さを差し引く。
%
%   column_rigid_zone は列1を柱脚側、列2を柱頭側とする。
%   値は剛域計算側で柱軸方向へ投影済みであり、本関数では
%   再投影しない。ブレースの取り付き位置を越えた剛域は、
%   分割した各区間で差し引く。通し柱の中間の柱端は対象外とする。
%
%   入力引数:
%     nominal_column    - 柱ごとの区間の並び（通し柱は1本とする）
%     lmc               - 各区間の構造心間距離 [nmec×1] (mm)
%     column_rigid_zone - 各区間の柱脚側・柱頭側の剛域長さ [nmec×2] (mm)
%     idsplit           - 分割した相手の柱番号 [nmec×1]（未分割は0）
%
%   出力引数:
%     lmc_bk - 座屈長さの計算に使う各区間の長さ [nmec×1] (mm)

% 柱の最下端と最上端の区間
idmec = nominal_column.idmec;
ic_base = idmec(:, 1);
ic_top = idmec(sub2ind(size(idmec), (1:size(idmec, 1))', ...
  nominal_column.idsub(:, 2)));
ic_end = [ic_base ic_top];

lmc_bk = lmc;
for j = 1:2
  % 分割した柱では、取り付き位置を越えた分を相手の区間からも引く。
  ic = [ic_end(:, j); nonzeros(idsplit(ic_end(:, j)))];
  lmc_bk(ic) = lmc_bk(ic) - column_rigid_zone(ic, j);
end

return
end
