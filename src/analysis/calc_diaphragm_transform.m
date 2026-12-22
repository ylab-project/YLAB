function [ke, ke_abs] = calc_diaphragm_transform(ke, xr, yr)
%calc_diaphragm_transform - 部材剛性に剛床の変位変換を適用する
%
%   [ke, ke_abs] = calc_diaphragm_transform(ke, xr, yr) は、
%   部材両端の水平変位に剛床重心回りの回転による変位を加える。
%   丸め誤差の判定用に、変換中に相殺する各項の絶対値を合計する。
%
%   入力引数:
%     ke - 全体座標系の部材剛性行列 [12×12]
%     xr, yr - 剛床重心から始端、終端までのX・Y方向距離 [1×2] (mm)
%
%   出力引数:
%     ke - 剛床変換後の部材剛性行列 [12×12]
%     ke_abs - 変換前の各項から求めた絶対値和 [12×12]

tg = calc_diaphragm_matrix(xr, yr);
tg_abs = abs(tg);
ke_abs = tg_abs' * abs(ke) * tg_abs;
ke = tg' * ke * tg;

return
end
