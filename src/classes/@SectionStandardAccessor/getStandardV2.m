function val = getStandardV2(obj, idsList)
%getStandardV2 - 現在のフェーズで選べるBRBの公称断面積を取得する
%
%   val = getStandardV2(obj, idsList) は、許容製品にある値を
%   重複を除いて昇順に返す。
%
%   入力引数:
%     idsList - 断面リスト番号
%
%   出力引数:
%     val - 公称断面積 (cm²)の行ベクトル。BRB以外は空。

val = [];
if obj.secList_.section_type(idsList) == PRM.BRB
  product = obj.getBrbProducts(idsList);
  val = unique(product.Anominal)';
end

return
end
