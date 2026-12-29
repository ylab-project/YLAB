function xlist = int2x(intx, xvar0, stvals)
%int2x - 探索対象の候補番号を全変数の設計値へ戻す
%
%   xlist = int2x(intx, xvar0, stvals) は、固定値と単一候補を保ち、
%   探索対象の列だけを候補値で置換する。
%
%   入力引数:
%     intx - 個体別の候補番号 [個体数×探索変数数]
%     xvar0 - 全変数の初期値 [1×nxvar]
%     stvals - 変数番号順の候補列 {nxvar×1}
%
%   出力引数:
%     xlist - 個体別の全設計変数 [個体数×nxvar]

idvar = find(cellfun(@numel, stvals) > 1);
xlist = repmat(xvar0, size(intx, 1), 1);
for k = 1:numel(idvar)
  v = idvar(k);
  xlist(:, v) = stvals{v}(intx(:, k));
end

return
end
