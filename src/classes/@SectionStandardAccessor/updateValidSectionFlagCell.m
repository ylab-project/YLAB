function updateValidSectionFlagCell(obj, idPhase)
%updateValidSectionFlagCell - 現在フェーズの有効断面フラグを更新する
%
%   updateValidSectionFlagCell(obj, idPhase) は、全フェーズのフラグから
%   指定フェーズの候補断面に対応する列を取り出して保存する。
%
%   入力引数:
%     obj - 断面規格値を管理するオブジェクト
%     idPhase - 現在フェーズID
%
%   出力引数:
%     なし（有効断面フラグを更新し、保存した候補と選定結果を消去）

% 同じフェーズ内で有効な行を変更したときも共通の呼称せいを求め直す。
obj.currentWfsRowCell_ = {};
% 選べる製品が変わると、同じ材料・面積・長さでも選定結果が変わる。
obj.currentBrbProductCell_ = {};
obj.currentBrbSelection = [];
nflag = numel(obj.validSectionFlagCell_);
obj.currentValidSectionFlagCell_ = cell(nflag, 1);
for idsList = 1:nflag
  obj.currentValidSectionFlagCell_{idsList} = ...
    obj.extractValidSectionFlags(idsList, idPhase);
end

return
end
