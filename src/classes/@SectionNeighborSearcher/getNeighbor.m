function [vup, vdw] = getNeighbor(obj, xvar, idvar, vtype_id, options)
%getNeighbor - 変数種別に応じた上下の候補値を取得する
%
%   [vup, vdw] = getNeighbor(obj, xvar, idvar, vtype_id, options) は、
%   指定変数の上下候補を値だけで返す。板厚対の連動変更は含めない。
%
%   入力引数:
%     obj - 近傍探索オブジェクト
%     xvar - 現在の設計変数 [1×nx]
%     idvar - 対象変数番号
%     vtype_id - 変数種別
%     options - 近傍の選択条件
%
%   出力引数:
%     vup, vdw - 上下の候補値 [n×1]

vup = zeros(0, 1);
vdw = zeros(0, 1);
switch vtype_id
  case PRM.WFS_H
    [vup, vdw] = obj.getNeighborH(xvar(idvar), idvar);
  case PRM.WFS_B
    [vup, vdw] = obj.getNeighborB(xvar(idvar), idvar);
  case PRM.WFS_TW
    [vup, vdw] = obj.getNeighborTw(xvar, idvar, options);
  case PRM.WFS_TF
    [vup, vdw] = obj.getNeighborTf(xvar, idvar, options);
  case PRM.HSS_D
    [vup, vdw] = obj.getNeighborD(xvar(idvar), idvar);
  case PRM.HSS_T
    [vup, vdw] = obj.getNeighborT(xvar, idvar, options);
  case PRM.BRB_V1
    [vup, vdw] = obj.getNeighborBrbV1(xvar(idvar), idvar);
  case PRM.BRB_V2
    [vup, vdw] = obj.getNeighborBrbV2(xvar(idvar), idvar);
end

return
end