function com = parse_steel_cost(com)
%parse_steel_cost - 入力部材から積算用の固定量を準備する
%
%   com = parse_steel_cost(com) は、解析用の柱分割前に、標準系の
%   距離と柱面・梁面の対応を確定する。断面寸法は固定しない。
%
%   入力引数:
%     com - 節点同一化と入力部材の接続を解決した共通データ
%
%   出力引数:
%     com - 入力部材単位のsteel_costを持つ共通データ
%       steel_cost.column - 柱の断面番号、標準階高による長さ、水平距離、
%         柱脚・柱頭で長さを増減する梁の断面番号、仕口長の計算入力
%       steel_cost.girder - 梁の断面番号、端点間距離、控除する柱の断面番号
%       steel_cost.brace  - 鉛直ブレースの断面番号、水平・鉛直距離、
%         控除する柱と上側の梁の断面番号
%       steel_cost.hbrace - 水平ブレースの断面番号と端点間距離

node = com.node;
mc = com.member.column;
mg = com.member.girder;
mb = com.member.brace;
mh = com.member.horizontal_brace;
stype = com.secmgr.idsec2stype;
idc = com.section.column.idsec(mc.idsecc);
idg = com.section.girder.idsec(mg.idsecg);
% 未指定の梁レベルを入力の層レベルで解決する。
level = mg.level;
ids = level == 0;
level(ids) = com.story.girder_level(mg.idstory(ids));

% 柱: 元の柱脚・柱頭間の標準階高と水平距離。
c = struct;
c.idsec = idc;
c.lm = zeros(numel(idc), 1);
for i = 1:numel(idc)
  first = node.idz(mc.idnode1(i));
  last = node.idz(mc.idnode2(i)) - 1;
  if last <= numel(com.floor.standard_height)
    c.lm(i) = sum(com.floor.standard_height(first:last)) ...
      - node.dz(mc.idnode1(i)) + node.dz(mc.idnode2(i));
  end
end
c.horizontal = hypot(node.x(mc.idnode2) - node.x(mc.idnode1), ...
  node.y(mc.idnode2) - node.y(mc.idnode1));
idg1 = [mc.idmeg_face1x mc.idmeg_face1y];
idg2 = [mc.idmeg_face2x mc.idmeg_face2y];
glv = [-inf; level];
glv1 = max(reshape(glv(idg1 + 1), size(idg1)), [], 2);
glv2 = max(reshape(glv(idg2 + 1), size(idg2)), [], 2);
glv1(~any(idg1, 2)) = 0;
glv2(~any(idg2, 2)) = 0;
c.lm = c.lm + glv2 - glv1;
steel = [false; stype(idg) ~= PRM.RCRS];
first = mc.idstory == min(mc.idstory);
lower_missing = ~ismember(mc.idnode1, mc.idnode2);
through1 = is_intermediate_connection(mc.idnode1, idg1, mg);
through2 = is_intermediate_connection(mc.idnode2, idg2, mg);
ids = idg1 > 0 & reshape(steel(idg1 + 1), size(idg1)) == ...
  (stype(idc) ~= PRM.RCRS) & ~through1 & (first | lower_missing);
idsec = [0; idg];
c.idsec_lower = reshape(idsec(idg1 + 1), size(idg1));
c.idsec_lower(~ids) = 0;
ids = idg2 > 0 & reshape(steel(idg2 + 1), size(idg2)) == ...
  (stype(idc) ~= PRM.RCRS) & through2;
[found, index] = max(ids, [], 2);
c.idsec_upper = idsec(idg2(sub2ind(size(idg2), (1:numel(idc))', ...
  index)) + 1);
c.idsec_upper(~found) = 0;
% 通し柱の入力部材の組と元の端部条件は帳票にも共用する。
c.idmec = com.nominal.column.idmec;
c.joint_bottom = prepare_joint(idg1, idg, level, mc, com);
c.joint_top = prepare_joint(idg2, idg, level, mc, com);

% 梁: 標準系の端点距離と控除する柱断面を固定する。
g = struct;
g.idsec = idg;
g.lm = standard_length(node, mg.idnode1, mg.idnode2);
g.cxl = com.member.property.cxl(mg.idme, :);
steel = [false; stype ~= PRM.RCRS];
faces = {mg.idsec_facel, mg.idsec_facer};
g.idsec_face = zeros(numel(idg), 2);
g.is_foundation = false(numel(idg), 2);
for j = 1:2
  face = faces{j};
  selected = select_column_face(face, stype(idg) ~= PRM.RCRS, ...
    stype ~= PRM.RCRS);
  selected(mg.isthrough(:, j)) = 0;
  g.idsec_face(:, j) = selected;
  g.is_foundation(:, j) = selected > 0 & ...
    steel(selected + 1) ~= (stype(idg) ~= PRM.RCRS);
end

% 鉛直ブレース: 元の接続位置の水平距離と上側梁断面。
b = struct;
b.idsec = com.section.brace.idsec(mb.idsecb);
b.Lx = calc_brace_Lx(mb, node);
b.idir = mb.idir;
glv = [0; level];
z1 = node.z_standard(mb.idnode1) + glv(mb.idmeg_selected1 + 1);
z2 = node.z_standard(mb.idnode2) + glv(mb.idmeg_selected2 + 1);
b.Lz = abs(z2 - z1);
idupper = mb.idmeg_selected2;
ids = z2 < z1;
idupper(ids) = mb.idmeg_selected1(ids);
idsec = [0; idg];
b.idsec_upper = idsec(idupper + 1);
b.idsec_column = zeros(numel(b.idsec), 2);
faces = {mb.idmec1, mb.idmec2};
nodes = {mc.idnode1, mc.idnode2};
ends = {mb.idnode1, mb.idnode2};
for j = 1:2
  face = faces{j};
  cn = [0; nodes{j}];
  ids = face > 0 & reshape(cn(face + 1), size(face)) == ends{j};
  [found, index] = max(ids, [], 2);
  selected = face(sub2ind(size(face), (1:numel(b.idsec))', index));
  selected(~found) = 0;
  idsec = [0; idc];
  b.idsec_column(:, j) = idsec(selected + 1);
end

% 水平ブレースも積算の標準系を使い、解析用階高に追従させない。
h.idsec = com.section.horizontal_brace.idsec(mh.idsechb);
h.lm = standard_length(node, mh.idnode1, mh.idnode2);
com.steel_cost = struct('column', c, 'girder', g, 'brace', b, 'hbrace', h);

return
end

function lm = standard_length(node, idn1, idn2)
%standard_length - 入力節点間の標準系距離を求める
%
%   lm = standard_length(node, idn1, idn2) は、Z座標に標準高さを使う。
%
%   入力引数:
%     node - 入力節点の座標
%     idn1, idn2 - 両端節点番号
%
%   出力引数:
%     lm - 節点間距離 (mm)

lm = sqrt((node.x(idn2) - node.x(idn1)).^2 + ...
  (node.y(idn2) - node.y(idn1)).^2 + ...
  (node.z_standard(idn2) - node.z_standard(idn1)).^2);

return
end

function joint = prepare_joint(idg, idsecg, level, column, com)
%prepare_joint - 仕口長に使う梁の断面・高さ・投影係数を準備する
%
%   joint = prepare_joint(idg, idsecg, level, column, com) は、
%   梁せいを変更しても不変の接続と投影係数を返す。
%
%   入力引数:
%     idg - 柱端の接続梁番号
%     idsecg - 梁から断面への対応
%     level - 梁レベル (mm)
%     column - 入力柱の標準系方向余弦
%     com - 梁の標準系方向余弦を持つ共通データ
%
%   出力引数:
%     joint - 仕口長を計算する固定入力

ids = [0; idsecg];
joint.idsec = reshape(ids(idg + 1), size(idg));
glv = [0; level];
joint.level = reshape(glv(idg + 1), size(idg));
cxl = com.member.property.cxl(com.member.girder.idme, :);
factor = [0; calc_girder_vertical_depth_projection( ...
  ones(numel(idsecg), 1), cxl)];
joint.girder_projection = reshape(factor(idg + 1), size(idg));
joint.column_projection = column_axial_projection(column.cz_std);

return
end