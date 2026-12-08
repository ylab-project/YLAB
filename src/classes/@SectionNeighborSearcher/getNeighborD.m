function [Dup, Ddw] = getNeighborD(obj, Dcur, idvar)
%getNeighborD - 外径Dの近傍候補を寸法だけで取得する
%
%   [Dup, Ddw] = getNeighborD(obj, Dcur, idvar) は、対象変数を外径に
%   使う代表断面が選べる候補断面の外径から、現在値より大きい最小値と
%   小さい最大値を返す。
%
%   入力引数:
%     obj   - SectionNeighborSearcherインスタンス
%     Dcur  - 現在の外径 [mm]
%     idvar - 対象変数ID（空なら候補なし）
%
%   出力引数:
%     Dup - 上側の候補寸法 [nup×1]（0または1行）
%     Ddw - 下側の候補寸法 [ndw×1]（0または1行）

[Dup, Ddw] = getNeighborStandard(obj, Dcur, idvar, PRM.HSS_D);

return
end
