function [idsec_face, angle, idseccb_face, is_foundation] = ...
  select_column_face(member, section, idsup2n)
%select_column_face - 自重と積算で梁端から控除する柱を選ぶ
%
%   [idsec_face, angle, idseccb_face, is_foundation] =
%     select_column_face(member, section, idsup2n) は、
%   S梁では最初のS柱、RC梁では最初の接続柱を下層優先で選ぶ。
%   通し梁の中間端では柱面を控除しない。
%
%   入力引数:
%     member  - 柱配置・柱脚断面と梁端の接続柱を持つ部材情報
%     section - 柱・梁断面と統一断面番号を持つ断面情報
%     idsup2n - 支点節点番号 [nsup×1]
%
%   出力引数:
%     idsec_face    - 左右の梁端に接続する柱の統一断面番号 [nmeg×2]
%     angle         - 接続柱の回転角 [nmeg×2] (度)
%     idseccb_face  - 支点のある梁端で接続柱が持つ柱脚断面番号
%                     [nmeg×2]（柱脚断面がない梁端は0）
%     is_foundation - S柱に接続し基礎柱の幅を参照するRC梁端 [nmeg×2]

mg = member.girder;
mc = member.column;
stype = section.property.type;
idg = section.girder.idsec(mg.idsecg);
idc = section.column.idsec(mc.idsecc);
is_steel_g = stype(idg) ~= PRM.RCRS;
steel = [false; stype(idc) ~= PRM.RCRS];
idsec = [0; idc];
an = [0; mc.angle];
idcb = [0; member.property.idseccb(mc.idme)];
faces = {mg.idmec1, mg.idmec2};
idmg2n = [mg.idnode1 mg.idnode2];
idsec_face = zeros(numel(idg), 2);
angle = zeros(numel(idg), 2);
idseccb_face = zeros(numel(idg), 2);
is_foundation = false(numel(idg), 2);
for j = 1:2
  face = faces{j};
  ids = face > 0 & (~is_steel_g | reshape(steel(face + 1), size(face)));
  [found, column] = max(ids, [], 2);
  selected = face(sub2ind(size(face), (1:numel(idg))', column));
  selected(~found | mg.isthrough(:, j)) = 0;
  idsec_face(:, j) = idsec(selected + 1);
  angle(:, j) = an(selected + 1);
  % 基礎柱は支点のある梁端だけで参照する。
  idseccb_face(:, j) = idcb(selected + 1) .* ismember(idmg2n(:, j), ...
    idsup2n);
  is_foundation(:, j) = ~is_steel_g & steel(selected + 1);
end

return
end
