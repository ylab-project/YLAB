function isvalid = extractValidSectionFlags(obj, idsList, idPhase)
%extractValidSectionFlags - 指定フェーズの有効断面フラグを取得する
%
%   isvalid = extractValidSectionFlags(obj, idsList) は、現在フェーズ用に
%   保存した有効断面フラグを返す。
%
%   isvalid = extractValidSectionFlags(obj, idsList, idPhase) は、全
%   フェーズの有効断面フラグから指定フェーズの候補断面の列を返す。
%
%   入力引数:
%     idsList - 断面リストID (スカラー整数、1～nlist)
%     idPhase - フェーズID (スカラー整数、省略可能)
%
%   出力引数:
%     isvalid - 有効断面のフラグ配列 (論理値配列)
%               行は全断面（断面番号順）、列はフェーズ内の候補断面
%
%   参考:
%     updateValidSectionFlagCell, getValidSectionDimension

if nargin < 3
  isvalid = obj.currentValidSectionFlagCell_{idsList};
  return
end

% 検定用の製品を含む表でも、寸法と同じ行のフラグを返す。
if idPhase == obj.idPhase_
  rows = obj.currentSectionRowCell_{idsList};
else
  [~, rows] = obj.secList_.getDimension(idsList, idPhase);
end
isvalid = obj.validSectionFlagCell_{idsList}(:, rows);

return
end
