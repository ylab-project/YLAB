function [dimension, idsection] = getValidSectionDimension(obj, idsec)
%getValidSectionDimension - 断面が選べる候補断面の寸法を取得する
%
%   dimension = getValidSectionDimension(obj, idsec)
%   [dimension, idsection] = getValidSectionDimension(obj, idsec) は、
%   断面が使う断面リストのうち、現在のフェーズに属し、その断面の
%   有効断面フラグが真の候補断面の寸法と行番号を返す。同じ断面リストを
%   使う断面でも、選べる候補断面は断面ごとに違う。同じ代表断面に属する
%   複数の断面番号を渡すと、すべての断面で有効な候補断面を返す。
%
%   入力引数:
%     obj - 断面規格値を管理するオブジェクト
%     idsec - 断面番号 [n×1]。同じ断面リストを使う断面とする
%
%   出力引数:
%     dimension - 候補断面の寸法 [m×列数]。列は getSectionDimension と同じ
%     idsection - 候補断面表の行番号 [m×1]
%
%   参考:
%     getSectionDimension, extractValidSectionFlags

idsList = obj.idMapper_.idSectionList(idsec(1));
% 有効断面フラグの行は断面番号、列は現在のフェーズの候補断面
isvalid = all(obj.currentValidSectionFlagCell_{idsList}(idsec, :), 1);
rows = obj.currentSectionRowCell_{idsList};
idsection = rows(isvalid);
dimension = obj.secList_.dimension_array{idsList}(idsection, :);

return
end
