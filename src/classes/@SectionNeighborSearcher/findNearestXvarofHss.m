function xlist = findNearestXvarofHss(obj, rephss, xlist0, ...
  ~, recalculate_variable)
%findNearestXvarofHss - 角形鋼管の代表断面から設計変数を求める
%
%   xlist = findNearestXvarofHss(obj, rephss, xlist0, options,
%   recalculate_variable) は、角形鋼管の寸法を規格値に合わせる。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     rephss - 代表断面寸法（mm）[nrephss×ndim×nlist]
%     xlist0 - 更新前の設計変数。空なら0で初期化する
%     options - 未使用
%     recalculate_variable - 更新する変数の論理配列。省略時は全変数
%
%   出力引数:
%     xlist - 候補ごとの設計変数 [nlist×nxvar]

if nargin < 5
  recalculate_variable = true(1, obj.idMapper_.nxvar);
end
xlist = obj.findNearestXvarofSteel(rephss, xlist0, PRM.HSS, ...
  recalculate_variable);

return
end
