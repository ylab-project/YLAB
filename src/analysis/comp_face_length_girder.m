function lfgirder = comp_face_length_girder(secdim, stype, idmg2sfl, ...
  idmg2sfr, idscb2s, cbsDf, cxl, idmg2n, idsup2n, member)
%comp_face_length_girder - 構造心から梁端の柱面までの距離を求める
%
%   lfgirder = comp_face_length_girder(secdim, stype, idmg2sfl, ...
%     idmg2sfr, idscb2s, cbsDf, cxl, idmg2n, idsup2n, member) は、
%   各梁端の柱面までの距離を梁の材軸方向に求める。
%
%   入力引数:
%     secdim - 断面寸法 [mm]
%     stype - 断面タイプ
%     idmg2sfl, idmg2sfr - 左端と右端の接続柱の統一断面番号
%     idscb2s - 柱脚に対応する柱の統一断面番号
%     cbsDf - 基礎柱の幅 [mm]
%     cxl - 梁の方向余弦 [nmeg×3]
%     idmg2n - 梁の端節点番号 [nmeg×2]
%     idsup2n - 支点節点番号
%     member - 梁端の接続柱と柱の回転角
%
%   出力引数:
%     lfgirder - 梁端のフェイス位置 [nmeg×2] (mm)

% 支点がある梁端だけで基礎柱の幅を考慮する。
Df = zeros(numel(stype) + 1, 1);
for i = 1:numel(idscb2s)
  j = idscb2s(i) + 1;
  Df(j) = max(Df(j), cbsDf(i));
end
outer_size = [0 0; calc_column_outer_size(secdim, stype, 1)];
angle = [0; member.column.angle];
ids = [false; stype == PRM.SECPROP_DIRECT];
faces = {idmg2sfl, idmg2sfr};
idmec = {member.girder.idmec1, member.girder.idmec2};
lfgirder = zeros(size(idmg2n));
for j = 1:2
  idsec = faces{j} + 1;
  D = reshape(Df(idsec), size(idsec)) .* ismember(idmg2n(:, j), idsup2n);
  Dx = reshape(outer_size(idsec, 1), size(idsec));
  Dy = reshape(outer_size(idsec, 2), size(idsec));
  % 断面性能で指定した柱は回転前のせいと幅を配置ごとに回転する。
  % 異なる向きの柱のせいと幅を組み合わせず、柱面までの距離を比べる。
  an = reshape(angle(idmec{j} + 1), size(idsec));
  an(~ids(idsec)) = 0;
  deduct = calc_girder_face_deduct(max(Dx, D), max(Dy, D), cxl, an);
  lfgirder(:, j) = max(deduct, [], 2);
end

return
end
