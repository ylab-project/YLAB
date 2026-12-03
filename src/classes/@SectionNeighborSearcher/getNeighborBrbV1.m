function [vup, vdw] = getNeighborBrbV1(obj, value, idvar)
%getNeighborBrbV1 - 座屈拘束ブレースのV1値の近傍候補を規格値から取得する
%
%   [vup, vdw] = getNeighborBrbV1(obj, value, idvar) は、対象変数の
%   すべての断面リストで選択可能な材料を上下に分けて返す。
%
%   入力引数:
%     obj   - SectionNeighborSearcherインスタンス
%     value - 現在のV1値
%     idvar - 対象変数ID（空なら候補なし）
%
%   出力引数:
%     vup - 上側の候補値 [nup×1]
%     vdw - 下側の候補値 [ndw×1]

[vup, vdw] = getNeighborStandard(obj, value, idvar, PRM.BRB_V1);

return
end
