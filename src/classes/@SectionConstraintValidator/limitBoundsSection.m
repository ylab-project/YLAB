function limitBoundsSection(obj)
%limitBoundsSection - 設計変数の上下限を外れる候補断面を無効にする
%
%   limitBoundsSection(obj) は、入力で下限値または上限値を指定した
%   設計変数ごとに、その変数を使う断面の候補断面のうち、対応する値が
%   範囲を外れるものを無効にする（SectionStandardAccessor の有効断面
%   フラグを更新）。対象はH形鋼・角形鋼管・円形鋼管の寸法の変数と、
%   座屈拘束ブレースの材料・公称断面積の変数である。
%
%   入力引数:
%     obj - SectionConstraintValidator インスタンス
%
%   出力引数:
%     なし
%
%   備考:
%     関連: SectionConstraintValidator, updateGlobalBounds

% 列は変数種別、断面リストの鉄骨形状、候補断面の寸法列。H形鋼のせいと
% 幅は呼称寸法の列、座屈拘束ブレースの材料は製品種別IDの列で比べる。
% 公称断面積は寸法の配列になく製品表から採るので、寸法列を0とする。
vdim = [PRM.WFS_H PRM.WFS PRM.SECDIM_WFS_H_NOM
  PRM.WFS_B PRM.WFS PRM.SECDIM_WFS_B_NOM
  PRM.WFS_TW PRM.WFS PRM.SECDIM_WFS_TW
  PRM.WFS_TF PRM.WFS PRM.SECDIM_WFS_TF
  PRM.HSS_D PRM.HSS PRM.SECDIM_HSS_D
  PRM.HSS_T PRM.HSS PRM.SECDIM_HSS_T
  PRM.HSR_D PRM.HSR PRM.SECDIM_HSR_D
  PRM.HSR_T PRM.HSR PRM.SECDIM_HSR_T
  PRM.BRB_V1 PRM.BRB PRM.SECLIST_BRB_PRODUCT
  PRM.BRB_V2 PRM.BRB 0];
[istarget, irow] = ismember(obj.idvar2vtype, vdim(:, 1));
isbounded = istarget & (~isnan(obj.inputLb_) | ~isnan(obj.inputUb_));
idsec2var = obj.idMapper_.idsec2var;
idsec2slist = obj.idsec2slist;
list_type = reshape(obj.secList_.section_type, 1, []);
idphase = obj.secList_.getMaxIdPhase();
flags = obj.standardAccessor_.validSectionFlagCell;
for iv = reshape(find(isbounded), 1, [])
  idim = vdim(irow(iv), 3);
  is_list = obj.isVarofSlist(iv, :) & list_type == vdim(irow(iv), 2);
  for idsList = find(is_list)
    % 全フェーズの候補断面について、対象変数に対応する値を調べる。
    [dimension, rows] = obj.secList_.getDimension(idsList, idphase);
    if isempty(rows)
      continue
    end
    if idim > 0
      value = dimension(:, idim);
    else
      value = obj.secList_.list{idsList}.Anominal(rows);
    end

    % 指定のない側はNaNで、比較が偽になるので制限しない。
    isout = value < obj.inputLb_(iv) | value > obj.inputUb_(iv);
    is_target = any(idsec2var == iv, 2) & idsec2slist == idsList;
    flags{idsList}(is_target, rows(isout)) = false;
  end
end
obj.standardAccessor_.validSectionFlagCell = flags;

return
end
