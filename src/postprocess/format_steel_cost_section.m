function [name, dim, mat] = format_steel_cost_section( ...
  stype, secdim, secmgr, material, idmat)
%format_steel_cost_section - 鉄骨数量に掲載する種類・断面・材料を返す
%
%   [name, dim, mat] = format_steel_cost_section(stype, secdim, ...
%   secmgr, material, idmat) は、断面リストに従って各欄を整える。
%   断面性能を指定した部材では形状寸法と材料名の欄を空欄とする。
%
%   入力引数:
%     stype - 断面種別
%     secdim - 対象断面の寸法とリスト対応
%     secmgr - 断面マネージャ
%     material - 材料表
%     idmat - 材料番号
%
%   出力引数:
%     name, dim, mat - 種類、鉄骨断面、材料名の文字列

if stype == PRM.SECPROP_DIRECT
  name = '断面性能';
  dim = '';
  mat = '';
  return
end
sl = secmgr.secList.list{secdim(PRM.MAPPED_SECDIM_SLIST)};
i = secdim(PRM.MAPPED_SECDIM_SECTION);
name = normalize_ss7_steel_type_name(sl.type{i});
if stype == PRM.TB
  sym = sl.label{i};
else
  sym = sl.symbol{i};
end
dim = format_steel_cost_dim(stype, secdim, sym);
mat = material.name{idmat};

return
end
