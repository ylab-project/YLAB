function [xlist, xup, xdw, idvartarget, idvlist] = ...
  enumerateNeighborWfsThick(obj, xvar, idvar, twortf, options)
%enumerateNeighborWfsThick - H形鋼の板厚候補を設計変数へ展開する
%
%   [xlist, xup, xdw, idvartarget, idvlist] = ...
%     enumerateNeighborWfsThick(obj, xvar, idvar, twortf, options) は、
%   板厚の上下候補を設計変数の行へ展開する。単独の断面では板厚対を
%   変更し、複数の断面で共有する変数では指定した1変数だけを変更する。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     xvar - 現在の設計変数 [1×nx]
%     idvar - 変更する設計変数の番号（空なら候補なし）
%     twortf - 板厚の種別（'tw': ウェブ厚、'tf': フランジ厚）
%     options - 寸法差の許容値を含むオプション
%
%   出力引数:
%     xlist - 上下の候補行 [n×nx]
%     xup - 上側の候補行 [nup×nx]
%     xdw - 下側の候補行 [ndw×nx]
%     idvartarget - 対応する断面の設計変数番号
%     idvlist - 上下の候補行番号（up, dw）

xvar = xvar(:)';

% 単独の断面ではウェブ厚とフランジ厚を対で変更する。
THICK_IDX = [PRM.SECDIM_WFS_TW PRM.SECDIM_WFS_TF];

[vup, vdw, upsec, dwsec, idvartarget] = getNeighborWfsThick( ...
  obj, xvar, idvar, twortf, options);
xup = zeros(0, numel(xvar));
xdw = zeros(0, numel(xvar));
if ~isempty(vup)
  xup = xvar;
  if size(idvartarget, 1) == 1
    xup(idvartarget(THICK_IDX)) = upsec(THICK_IDX);
  else
    xup(idvar) = vup;
  end
end
if ~isempty(vdw)
  xdw = xvar;
  if size(idvartarget, 1) == 1
    xdw(idvartarget(THICK_IDX)) = dwsec(THICK_IDX);
  else
    xdw(idvar) = vdw;
  end
end
xlist = [xup; xdw];
idvlist.up = 1:size(xup, 1);
idvlist.dw = size(xup, 1) + (1:size(xdw, 1));

return
end