function values = getCommonSectionValues(obj, idrep2sec, idim)
%getCommonSectionValues - 代表断面間で共通に選べる寸法列の値を返す
%
%   values = getCommonSectionValues(obj, idrep2sec, idim) は、各代表断面の
%   所属断面すべてで有効な候補から指定列を取り、代表断面間の共通値を返す。
%
%   入力引数:
%     obj       - 断面の近傍を探索するクラス
%     idrep2sec - 対象変数を共有する代表断面に対応する断面番号 [n×1]
%     idim      - 公称せいまたはBRB材料IDを格納する寸法列の番号
%
%   出力引数:
%     values - 昇順の共通値 [m×1]。代表断面または共通値がない場合は空

values = zeros(0, 1);
for i = 1:numel(idrep2sec)
  idsec = obj.idMapper_.getSectionsWithSameRepresentative(idrep2sec(i));
  dimension = obj.standardAccessor_.getValidSectionDimension(idsec);
  if i == 1
    values = unique(dimension(:, idim));
  else
    values = intersect(values, dimension(:, idim));
  end
end

return
end
