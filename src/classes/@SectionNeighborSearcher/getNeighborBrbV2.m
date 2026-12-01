function [vup, vdw] = getNeighborBrbV2(obj, value, idvar)
%getNeighborBrbV2 - 座屈拘束ブレースのV2値の近傍候補を規格値から取得する
%
%   [vup, vdw] = getNeighborBrbV2(obj, value, idvar) は、対象変数の
%   断面リストにあるV2値の規格値から上下1段の候補を返す。
%
%   入力引数:
%     obj   - SectionNeighborSearcherインスタンス
%     value - 現在のV2値
%     idvar - 対象変数ID（空なら候補なし）
%
%   出力引数:
%     vup - 上側の候補値 [nup×1]
%     vdw - 下側の候補値 [ndw×1]

[vup, vdw] = getNeighborStandard(obj, value, idvar, PRM.BRB_V2);

return
end
