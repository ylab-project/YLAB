function val = getStandardV1(obj, idsList)
%getStandardV1 - 現在のフェーズで選べるBRBの材料IDを取得する
%
%   val = getStandardV1(obj, idsList) は、許容製品にある値を
%   重複を除いて昇順に返す。
%
%   入力引数:
%     idsList - 断面リスト番号
%
%   出力引数:
%     val - 材料IDの行ベクトル。BRB以外は空。

val = [];
if obj.secList_.section_type(idsList) == PRM.BRB
  product = obj.getBrbProducts(idsList);
  val = unique(product.dimension(:, PRM.SECLIST_BRB_PRODUCT))';
end

return
end
