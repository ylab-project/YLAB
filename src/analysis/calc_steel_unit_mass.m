function mass = calc_steel_unit_mass(secdim, secmgr, A)
%calc_steel_unit_mass - 鉄骨積算用の単位長さ当たり質量を求める
%
%   mass = calc_steel_unit_mass(secdim, secmgr, A) は、BRBには製品表の
%   単位質量を使い、一般の鋼材には断面積と鋼材密度を使う。
%
%   入力引数:
%     secdim - 選定した断面と製品行 [nsec×7]
%     secmgr - 断面種別と製品表を持つ断面管理
%     A - 断面積 [nsec×1] (mm²)
%
%   出力引数:
%     mass - 断面別の単位長さ当たり質量 [nsec×1] (t/mm)

mass = A * PRM.RHOS * 1e-9;
mass(secmgr.idsec2stype == PRM.RCRS) = 0;
is_brb = secmgr.idsec2stype == PRM.BRB;
if any(is_brb)
  product = secmgr.getListRecord(secdim(is_brb, :));
  mass(is_brb) = product.rho * 1e-6;  % kg/m → t/mm
end

return
end
