function tg = calc_diaphragm_matrix(xr, yr)
%calc_diaphragm_matrix - 剛床の変位変換行列を作成
%
%   tg = calc_diaphragm_matrix(xr, yr) は、剛床重心の回転による
%   水平変位を部材の始端と終端に加える変換行列を返す。全体座標系の
%   部材剛性は ke = tg' * ke * tg、部材端変位は tg * d で変換する。
%
%   入力引数:
%     xr, yr - 剛床重心から始端、終端までのX・Y方向距離 [1×2] (mm)
%
%   出力引数:
%     tg - 剛床の変位を部材両端の変位に変換する行列 [12×12]

tg = eye(12);
tg(1,6) = -yr(1);
tg(2,6) = xr(1);
tg(7,12) = -yr(2);
tg(8,12) = xr(2);

return
end
