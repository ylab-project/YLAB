function sigu_col = calc_sigu_col(Fcol, idmec1, idmec2)
%calc_sigu_col - 梁端に接続する柱材の引張強さを算定
%
%   sigu_col = calc_sigu_col(Fcol, idmec1, idmec2) は、計算編(6.62)式の
%   σu = min(柱材の引張強さ, 梁フランジの引張強さ) のうち、柱材の
%   引張強さを梁端ごとに算定する。梁端に接続する柱の最小値を採る。
%
%   入力引数:
%     Fcol - 柱の基準強度 [nc×1] (N/mm^2)
%     idmec1 - 左端に接続する柱の番号 [n×k]（余りは0）
%     idmec2 - 右端に接続する柱の番号 [n×k]（余りは0）
%
%   出力引数:
%     sigu_col - 左右端の柱材の引張強さ [n×2] (N/mm^2)
%       （接続する柱がない端はInf）

% 番号0（接続する柱なし）はInfを参照させる
values = [inf; calc_F2sigu(Fcol(:))];
sigu_col = [min(reshape(values(idmec1 + 1), size(idmec1)), [], 2) ...
  min(reshape(values(idmec2 + 1), size(idmec2)), [], 2)];

return
end
