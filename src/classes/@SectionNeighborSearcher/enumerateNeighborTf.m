function [xlist, xup, xdw, idvartarget, idvlist] = ...
  enumerateNeighborTf(obj, xvar, idvar, options)
%enumerateNeighborTf - フランジ厚tfの近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvartarget, idvlist] = ...
%     enumerateNeighborTf(obj, xvar, idvar, options) は、板厚の上下候補を
%   返す。単独のH形鋼断面では選んだ断面の板厚対を使う。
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

[xlist, xup, xdw, idvartarget, idvlist] = ...
  enumerateNeighborWfsThick(obj, xvar, idvar, 'tf', options);

return
end
