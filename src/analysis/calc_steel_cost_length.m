function lm = calc_steel_cost_length(secdim, secmgr, steel_cost, section)
%calc_steel_cost_length - 入力部材の積算長を断面寸法から計算する
%
%   lm = calc_steel_cost_length(secdim, secmgr, steel_cost, section) は、
%   前処理済みの基準長に候補断面の延長・控除を反映する。
%   解析節点や分割後の部材番号は参照しない。鉛直ブレースと水平ブレースの
%   長さはSS7積算マニュアル 4.4.5・4.4.7による。
%
%   入力引数:
%     secdim - 写像済み断面寸法 [nsec×7]
%     secmgr - 断面管理
%     steel_cost - parse_steel_costで確定した積算用固定入力
%     section - 柱断面と柱脚断面
%
%   出力引数:
%     lm - 入力部材ごとの積算長 (mm)
%       column - 柱 [nc×1]
%       girder - 梁 [ng×1]
%       brace  - 鉛直ブレース [nb×1]
%       hbrace - 水平ブレース [nhb×1]

stype = secmgr.idsec2stype;
Hg = [0; calc_girder_section_depth(secdim, stype, (1:size(secdim, 1))')];
Dc = [0 0; calc_column_outer_size(secdim, stype, 3)];
c = steel_cost.column;
% 梁天端の高低差を含め、候補断面ごとに最も低い梁下面までを測る。
idsec = c.joint_bottom.idsec;
Hlower = reshape(Hg(idsec + 1), size(idsec)) - c.joint_bottom.level;
Hupper = reshape(Hg(c.idsec_upper + 1), size(c.idsec_upper)) ...
  - c.joint_top.level;
vertical = c.lm + max(Hlower .* (idsec > 0), [], 2) ...
  - max(Hupper .* (c.idsec_upper > 0), [], 2);
lm.column = vertical;
ids = c.horizontal > 0;
lm.column(ids) = sqrt(vertical(ids).^2 + c.horizontal(ids).^2);

% 基礎柱の幅は候補の柱径から計算する。
cb = section.column_base;
idscb2s = section.column.idsec(cb.idsecc);
cbs = calc_column_base_section(secdim(idscb2s, 1), cb.property, ...
  cb, secmgr.column_base_list);
g = steel_cost.girder;
[face_x, face_y] = calc_column_face_dimension(Dc, g, cbs.Df);
deduct = calc_girder_face_deduct(face_x, face_y, g.cxl, g.angle);
lm.girder = g.lm - sum(deduct, 2);

b = steel_cost.brace;
D1 = Dc(sub2ind(size(Dc), b.idsec_column(:, 1) + 1, b.idir));
D2 = Dc(sub2ind(size(Dc), b.idsec_column(:, 2) + 1, b.idir));
Lx = b.Lx - (D1 + D2) / 2;
Lz = b.Lz - Hg(b.idsec_upper + 1);
lm.brace = sqrt(Lx.^2 + Lz.^2);
lm.hbrace = steel_cost.hbrace.lm;

return
end
