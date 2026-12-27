function xlist = findNearestXvarofHsr(obj, rephsr, xlist, ...
  ~, recalculate_variable)
%findNearestXvarofHsr - 円形鋼管の外径と板厚を設計変数に設定する
%
%   xlist = findNearestXvarofHsr(obj, rephsr, xlist, options,
%   recalculate_variable) は、代表断面の外径と板厚を候補順に返す。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     rephsr - 外径と板厚（mm）を含む代表断面 [nrephsr×ndim×nlist]
%     xlist - 更新前の設計変数 [nlist×nxvar]
%     options - 未使用
%     recalculate_variable - 更新する変数の論理配列。省略時は全変数
%
%   出力引数:
%     xlist - 候補ごとの設計変数 [nlist×nxvar]

if isempty(rephsr)
  return
end
if nargin < 5
  recalculate_variable = true(1, obj.idMapper_.nxvar);
end
vars = obj.idMapper_.idrephsr2var;
for i = 1:size(vars, 1)
  for j = 1:2
    iv = vars(i, j);
    if iv > 0 && recalculate_variable(iv)
      xlist(:, iv) = reshape(rephsr(i, j, :), [], 1);
    end
  end
end

return
end
