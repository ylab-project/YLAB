function [product, rows] = getValidBrbProducts(obj, idsec)
%getValidBrbProducts - 断面が選べる座屈拘束ブレースの製品行を取得する
%
%   [product, rows] = getValidBrbProducts(obj, idsec) は、断面が使う
%   断面リストのうち、現在のフェーズに属し、その断面の有効断面フラグが
%   真の製品行を返す。同じ代表断面に属する複数の断面番号を渡すと、
%   すべての断面で有効な製品行を返す。
%
%   入力引数:
%     idsec - 断面番号 [n×1]。同じ断面リストを使う断面とする
%
%   出力引数:
%     product - 材料・公称断面積・限界座屈長さを含む製品表
%     rows - 元の製品表の行番号 [m×1]
%
%   参考:
%     getBrbProducts, getValidSectionDimension

[~, rows] = obj.getValidSectionDimension(idsec);
idsList = obj.idMapper_.idSectionList(idsec(1));
product = obj.secList_.list{idsList}(rows, :);

return
end
