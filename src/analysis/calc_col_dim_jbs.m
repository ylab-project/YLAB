function m_num_col = calc_col_dim_jbs(member, secdim_col, Fcol, ...
  idmec1, idmec2)
%calc_col_dim_jbs - 無次元化曲げ耐力mの柱で決まる項を梁端ごとに算定
%
%   m_num_col = calc_col_dim_jbs(member, secdim_col, Fcol, idmec1, ...
%     idmec2) は、計算編(6.67)式の梁ウェブ接合部の無次元化曲げ耐力mの
%   うち、柱で決まる項 4*t_cf*sqrt(b_j*σ_cy) を柱ごとに計算する。
%   梁端に柱頭が接続する柱（下階の柱）の最小値を採る。角形鋼管の柱
%   だけを対象とし、円形鋼管の柱はInf（m=1）とする。
%
%   入力引数:
%     member - 柱の部材番号と部材断面タイプを含む部材情報
%     secdim_col - 柱の断面寸法 [nc×2以上] (mm)
%     Fcol - 柱の基準強度 [nc×1] (N/mm^2)
%     idmec1 - 左端に柱頭が接続する柱の番号 [n×k]（余りは0）
%     idmec2 - 右端に柱頭が接続する柱の番号 [n×k]（余りは0）
%
%   出力引数:
%     m_num_col - 左右端の柱で決まる項 [n×2]、対象の柱がない端はInf

col = member.column;
nc = length(col.idme);

% 角形鋼管の柱は 4*t*sqrt((D-2t)*F)、その他の柱はInfとする
m_num = inf(nc, 1);
is_hss = member.property.section_type(col.idme) == PRM.HSS;
D = secdim_col(is_hss, 1);
t = secdim_col(is_hss, 2);
m_num(is_hss) = 4 .* t .* sqrt((D - 2.*t) .* Fcol(is_hss));

% 番号0（対象の柱なし）はInfを参照させる
values = [inf; m_num];
m_num_col = [min(reshape(values(idmec1 + 1), size(idmec1)), [], 2) ...
  min(reshape(values(idmec2 + 1), size(idmec2)), [], 2)];

return
end
