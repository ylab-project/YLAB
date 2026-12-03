function [product, rows] = getBrbProducts(obj, idlist, idphase)
%getBrbProducts - 指定フェーズに属するBRB製品行を取得する
%
%   [product, rows] = getBrbProducts(obj, idlist, idphase) は、
%   製品表と元の行番号を同じ順序で返す。
%
%   入力引数:
%     idlist - 断面リスト番号
%     idphase - 対象フェーズ（省略時は現在のフェーズ）
%
%   出力引数:
%     product - 材料・公称断面積・限界座屈長さを含む製品表
%     rows - 元の製品表の行番号

if nargin < 3
  idphase = obj.idPhase_;
end
[~, rows] = obj.getSectionDimension(idlist, idphase);
product = obj.secList_.list{idlist}(rows, :);

return
end
