function [xlist, xup, xdw, idvlist] = enumerateNeighborH( ...
  obj, xvar, idvar, ~, delta)
%enumerateNeighborH - H寸法の近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvlist] = enumerateNeighborH(obj, xvar,
%     idvar, options, delta) は、getNeighborH が選んだ寸法から
%   候補行を作る。
%   上側の候補行の後に下側の候補行を並べる。
%
%   入力引数:
%     obj     - SectionNeighborSearcherインスタンス
%     xvar    - 現在の変数値 [1×nx]
%     idvar   - 対象変数ID（空なら候補なし）
%     options - 共通オプション（未使用）
%     delta   - 探索範囲 [mm]（省略時150）
%
%   出力引数:
%     xlist  - 上下の候補行 [n×nx]
%     xup    - 上側の候補行 [nup×nx]
%     xdw    - 下側の候補行 [ndw×nx]
%     idvlist - 上下の候補行番号（up, dw）

if nargin == 4
  delta = 150;
end
[vup, vdw] = obj.getNeighborH(xvar(idvar),idvar,delta);
[xlist, xup, xdw, idvlist] = expandNeighborValues(xvar, idvar, vup, vdw);

return
end