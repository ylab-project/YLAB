function [vup, vdw] = getNeighborBrbV2(obj, xvar, idvar)
%getNeighborBrbV2 - 座屈拘束ブレースのV2値の近傍候補を取得する
%
%   [vup, vdw] = getNeighborBrbV2(obj, xvar, idvar) は、対象変数を使う
%   代表断面が選べる製品のうち現在の材料に合うものの公称断面積から、
%   現在値より大きい最小値と小さい最大値を返す。
%
%   入力引数:
%     obj   - SectionNeighborSearcherインスタンス
%     xvar - 現在の材料と目標面積を含む設計変数
%     idvar - 対象変数ID（空なら候補なし）
%
%   出力引数:
%     vup - 上側の候補値 [nup×1]
%     vdw - 下側の候補値 [ndw×1]

[vup, vdw] = getNeighborStandard(obj, xvar, idvar, PRM.BRB_V2);

return
end
