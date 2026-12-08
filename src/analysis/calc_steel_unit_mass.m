function mass = calc_steel_unit_mass(A, stype)
%calc_steel_unit_mass - 鉄骨積算用の単位長さ当たり質量を求める
%
%   mass = calc_steel_unit_mass(A, stype) は、鋼材の実断面積から
%   積算用の質量を求める。BRBには選定製品の芯材実断面積を使う。
%
%   入力引数:
%     A     - 鋼材の実断面積 [nsec×1] (mm²)
%     stype - 断面種別 [nsec×1]
%
%   出力引数:
%     mass - 断面別の単位長さ当たり質量 [nsec×1] (t/mm)

mass = A * PRM.RHOS * 1e-9;
mass(stype == PRM.RCRS) = 0;

return
end
