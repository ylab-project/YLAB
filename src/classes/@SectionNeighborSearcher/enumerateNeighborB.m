function [xlist, xup, xdw, idvlist] = enumerateNeighborB( ...
  obj, xvar, idvar, ~)
%enumerateNeighborB - フランジ幅Bの近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvlist] = enumerateNeighborB(obj, xvar, idvar, ~)
%   は、上側、下側の順に対象変数だけを変更した候補行を返す。
%
%   入力引数:
%     obj     - SectionNeighborSearcherインスタンス
%     xvar    - 現在の変数値 [1×nx]
%     idvar   - 対象変数ID（空なら候補なし）
%     options - 共通オプション（未使用）
%
%   出力引数:
%     xlist   - 上下の候補行 [n×nx]
%     xup     - 上側の候補行 [nup×nx]
%     xdw     - 下側の候補行 [ndw×nx]
%     idvlist - 上下の候補行番号（up, dw）

[vup, vdw] = obj.getNeighborB(xvar(idvar), idvar);
[xlist, xup, xdw, idvlist] = expandNeighborValues(xvar, idvar, vup, vdw);

return
end