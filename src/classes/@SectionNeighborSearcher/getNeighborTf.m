function [vup, vdw, upsec, dwsec, idvartarget] = getNeighborTf( ...
  obj, xvar, idvar, options)
%getNeighborTf - H形鋼のフランジ厚の上下候補値と対応断面を取得する
%
%   [vup, vdw, upsec, dwsec, idvartarget] = ...
%     getNeighborTf(obj, xvar, idvar, options) は、同じ寸法範囲の
%   規格断面から板厚の上下候補を選ぶ。候補行への展開は行わない。
%
%   入力引数:
%     obj - 近傍探索オブジェクト
%     xvar - 現在の設計変数 [1×nx]
%     idvar - 対象変数番号
%     options - 寸法差の許容値を含むオプション
%
%   出力引数:
%     vup, vdw - 上下の板厚候補 [n×1]
%     upsec, dwsec - 上下の候補値を選んだ断面寸法
%     idvartarget - 対応する断面の設計変数番号

[vup, vdw, upsec, dwsec, idvartarget] = getNeighborWfsThick( ...
  obj, xvar, idvar, 'tf', options);

return
end