function [vup, vdw] = getNeighborB(obj, value, idvar)
%getNeighborB - フランジ幅Bの近傍候補を選べる候補断面から取得する
%
%   [vup, vdw] = getNeighborB(obj, value, idvar) は、対象変数を使う
%   代表断面が選べる候補断面の公称幅から、現在値より大きい最小値と
%   小さい最大値を返す。
%
%   入力引数:
%     obj   - SectionNeighborSearcherインスタンス
%     value - 現在のフランジ幅 [mm]
%     idvar - 対象変数ID（空なら候補なし）
%
%   出力引数:
%     vup - 上側の候補寸法 [nup×1]
%     vdw - 下側の候補寸法 [ndw×1]

[vup, vdw] = getNeighborStandard(obj, value, idvar, PRM.WFS_B);

return
end
