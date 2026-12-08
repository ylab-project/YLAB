function [dimension, idsection] = getSectionDimension(obj, idList, idPhase)
%getSectionDimension - 断面寸法配列を取得
%   dimension = getSectionDimension(obj, idList, idPhase) は、
%   指定された断面リストの寸法配列を取得します。
%   [dimension, idsection] = getSectionDimension(...) は、各行に
%   対応する候補断面表の行番号もあわせて返します。
%
%   入力引数:
%     obj - 断面規格値を管理するオブジェクト
%     idList  - 断面リストID (スカラー整数)
%     idPhase - フェーズID (スカラー整数、省略可能)
%               省略時はobj.idPhase_を使用
%
%   出力引数:
%     dimension - 断面寸法配列
%                 WFS: [n×7] (H,B,tw,tf,r,Aw,Af)
%                 HSS: [n×3] (D,t,r)
%                 BRB: [n×4] (V1,V2,index,materialId)
%                 RCRS: 断面タイプに依存
%     idsection - 候補断面表の行番号 [n×1]
%
%   例:
%     dim = accessor.getSectionDimension(1);
%     dim = accessor.getSectionDimension(2, 999);
%
%   参考:
%     SectionListHandler.getDimension

% 引数の検証
if nargin < 2
  error('SectionStandardAccessor:InvalidArgs', '断面リストIDが必要です');
end

% 現在フェーズの行番号はフェーズ切替時に更新される。
if nargin < 3
  idsection = obj.currentSectionRowCell_{idList};
  dimension = obj.secList_.dimension_array{idList}(idsection, :);
else
  [dimension, idsection] = obj.secList_.getDimension(idList, idPhase);
end

return
end
