function updateValidSectionFlagCell(obj, idPhase)
%updateValidSectionFlagCell - 現在フェーズの有効断面フラグを更新する
%
%   updateValidSectionFlagCell(obj, idPhase) は、全フェーズのフラグから
%   指定フェーズの候補断面に対応する列を取り出して保存する。
%
%   入力引数:
%     idPhase - 現在フェーズID
%
%   出力引数:
%     なし（現フェーズの有効断面フラグを更新）

nflag = numel(obj.validSectionFlagCell_);
obj.currentValidSectionFlagCell_ = cell(nflag, 1);
for idsList = 1:nflag
  obj.currentValidSectionFlagCell_{idsList} = ...
    obj.extractValidSectionFlags(idsList, idPhase);
end

return
end
