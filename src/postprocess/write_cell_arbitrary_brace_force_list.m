function [head, body] = write_cell_arbitrary_brace_force_list(...
  com, result, icase)
%write_cell_arbitrary_brace_force_list - 任意配置鉛直ブレース応力表を作る
%
%   [head, body] = write_cell_arbitrary_brace_force_list(...
%     com, result, icase) は、指定ケースの部材長、軸力N、水平力Qを
%   任意配置の鉛直ブレースごとに1行にまとめる。
%
%   入力引数:
%     com    - ブレースの配置と両端の層・軸
%     result - 解析部材長 [mm]、部材端応力とブレースの水平力 [N]
%     icase  - 荷重ケース番号
%
%   出力引数:
%     head - 見出し2行と単位行
%     body - 任意配置1本につき1行の一次応力表

head = cell(3, 9);
head(1, :) = {'ﾌﾚｰﾑ','下端','','上端','','符号','部材長','N','Q'};
head(2, 2:5) = {'層','軸','層','軸'};
head(3, 7:9) = {'mm','kN','kN'};

brace = com.member.brace;
nb = com.nominal.brace;
ids = find(nb.type == PRM.BRACE_MEMBER_TYPE_ARBITRARY);
body = cell(numel(ids), size(head, 2));
% 地震ケースは鉛直ブレース応力表と同じ符号で水平力を表示する。
lcdir = com.loadcase.dir(icase);
q_out = result.Qnb(ids, icase) / 1000;
if ismember(lcdir, [PRM.EXP, PRM.EXN, PRM.EYP, PRM.EYN])
  q_out = -q_out;
end
for i = 1:numel(ids)
  inb = ids(i);
  ib = nb.idmeb(inb, 1);
  im = brace.idme(ib);
  % 基礎部で解析節点を分割しても、配置で指定した層と軸を表示する。
  body(i, 1:6) = {brace.frame_name{ib}, ...
    com.baseline.z.name{brace.idz(ib, 1)}, brace.coord_name{ib, 1}, ...
    com.baseline.z.name{brace.idz(ib, 2)}, brace.coord_name{ib, 2}, ...
    brace.section_name{ib}};
  body{i, 7} = fmt_ceil_abs(result.lm(im), 0);
  body{i, 8} = fmt_ceil_abs(result.rs0(im, 1, icase) / 1000, 1);
  body{i, 9} = fmt_ceil_abs(q_out(i), 1);
end

return
end
