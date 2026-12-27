function val = getNominalH(obj, idsList)
% getNominalH - H形鋼の呼称せいを取得
%
% H形鋼（WFS）断面リストの呼称せいを取得する。
% 例: H400x200の場合、400を返す。
%
% 入力:
%   idsList - 断面リストID（スカラー）
%
% 出力:
%   val - 呼称せいの配列（1 x n）
%         WFS以外の断面タイプの場合は空配列

if obj.secList_.section_type(idsList) == PRM.WFS
  val = obj.secList_.getDimensionValues(idsList, PRM.SECDIM_WFS_H_NOM, ...
    obj.idPhase_);
else
  val = [];
end

return
end