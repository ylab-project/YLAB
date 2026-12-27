function xlist = findNearestXvarofBraceSteel(obj, sdlist, ...
  is_bsteel, xlist0, recalculate_variable)
%findNearestXvarofBraceSteel - ブレース鋼材の設計変数を設定する
%
%   xlist = findNearestXvarofBraceSteel(obj, sdlist, is_bsteel,
%   xlist0, recalculate_variable) は、ブレース鋼材の寸法を候補順に返す。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     sdlist - 候補別の断面寸法 [nsec×ndim×nlist]
%     is_bsteel - 対象断面を示す論理配列 [nsec×1]
%     xlist0 - 更新前の設計変数 [nlist×nxvar]
%     recalculate_variable - 更新する変数の論理配列。省略時は全変数
%
%   出力引数:
%     xlist - 候補ごとの設計変数 [nlist×nxvar]

nlist = size(sdlist, 3);
xlist = reshape(xlist0, nlist, []);
if nargin < 5
  recalculate_variable = true(1, obj.idMapper_.nxvar);
end
idsec2var = obj.idMapper_.idsec2var;
for isec = reshape(find(is_bsteel), 1, [])
  vars = idsec2var(isec, :);
  vars = vars(vars > 0);
  % 更新しない変数の列も含めて寸法の列番号を決める。
  for j = reshape(find(recalculate_variable(vars)), 1, [])
    xlist(:, vars(j)) = reshape(sdlist(isec, j, :), [], 1);
  end
end

return
end
