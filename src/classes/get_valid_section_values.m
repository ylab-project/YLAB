function values = get_valid_section_values(accessor, mapper, idvar, vtype)
%get_valid_section_values - 変数を共有する代表断面の候補寸法を集める
%
%   values = get_valid_section_values(accessor, mapper, idvar, vtype)
%   は、代表断面ごとに選べる寸法を求め、その和集合を返す。
%
%   入力引数:
%     accessor - 断面規格値を管理するオブジェクト
%     mapper - 断面と設計変数の対応
%     idvar - 設計変数番号
%     vtype - 幅、外径または板厚の変数種別
%
%   出力引数:
%     values - 昇順の候補寸法 [候補数×1] (mm)

switch vtype
  case PRM.WFS_B
    idim = PRM.SECDIM_WFS_B;
  case PRM.WFS_TW
    idim = PRM.SECDIM_WFS_TW;
  case PRM.WFS_TF
    idim = PRM.SECDIM_WFS_TF;
  case PRM.HSS_D
    idim = PRM.SECDIM_HSS_D;
  case PRM.HSS_T
    idim = PRM.SECDIM_HSS_T;
end
if vtype == PRM.HSS_D || vtype == PRM.HSS_T
  ids = mapper.idrephss2sec(mapper.idrephss2var(:, idim) == idvar);
else
  ids = mapper.idrepwfs2sec(mapper.idrepwfs2var(:, idim) == idvar);
  % フランジ幅の目標値は実寸法ではなく呼称幅で選ぶ。
  if vtype == PRM.WFS_B
    idim = PRM.SECDIM_WFS_B_NOM;
  end
end
rows = cell(numel(ids), 1);
for k = 1:numel(ids)
  idsec = mapper.getSectionsWithSameRepresentative(ids(k));
  dimension = accessor.getValidSectionDimension(idsec);
  rows{k} = dimension(:, idim);
end
values = unique(vertcat(zeros(0, 1), rows{:}));

return
end
