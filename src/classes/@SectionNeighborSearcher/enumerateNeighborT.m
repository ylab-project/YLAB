function [xlist, xup, xdw, idvartarget, idvlist] = ...
  enumerateNeighborT(obj, xvar, idvar, options)
%enumerateNeighborT - 角形鋼管の板厚tの近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvartarget, idvlist] = ...
%     enumerateNeighborT(obj, xvar, idvar, options) は、板厚の上下候補を
%   返す。対象変数だけを変更する。
%
%   入力引数:
%     obj     - SectionNeighborSearcherインスタンス
%     xvar    - 現在の変数値 [1×nx]
%     idvar   - 対象変数ID（空なら候補なし）
%     options - 寸法差の許容値を含むオプション
%
%   出力引数:
%     xlist       - 上下の候補行 [n×nx]
%     xup         - 上側の候補行 [nup×nx]
%     xdw         - 下側の候補行 [ndw×nx]
%     idvartarget - 対応する断面の設計変数番号
%     idvlist     - 上下の候補行番号（up, dw）

[vup, vdw, ~, ~, idvartarget] = obj.getNeighborT(xvar, idvar, options);
xup = zeros(0, numel(xvar));
xdw = zeros(0, numel(xvar));
if ~isempty(vup)
  xup = xvar;
  xup(idvar) = vup;
end
if ~isempty(vdw)
  xdw = xvar;
  xdw(idvar) = vdw;
end
xlist = [xup; xdw];
idvlist.up = 1:size(xup, 1);
idvlist.dw = size(xup, 1) + (1:size(xdw, 1));

return
end