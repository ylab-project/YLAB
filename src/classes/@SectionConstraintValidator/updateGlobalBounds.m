function updateGlobalBounds(obj)
%updateGlobalBounds - 現在フェーズの設計変数の上下限を更新する
%
%   updateGlobalBounds(obj) は、現在フェーズの断面規格値と変数対応から
%   全断面リストの上下限を統合し、入力で指定した下限値・上限値で狭めて
%   保持する。候補の寸法や有効断面フラグには依存しないため、構築時と
%   フェーズ設定時に更新する。
%
%   入力引数:
%     obj - SectionConstraintValidatorオブジェクト
%
%   出力引数:
%     なし

% 入力の指定がない変数はNaNで、断面リストから決まる範囲のままとする。
obj.lb = max(obj.getGlobalLowerBounds(), obj.inputLb_);
obj.ub = min(obj.getGlobalUpperBounds(), obj.inputUb_);

return
end
