function [xlist, xup, xdw, idvlist] = expandNeighborValues( ...
  xvar, idvar, vup, vdw)
%expandNeighborValues - 上下の候補値を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvlist] = expandNeighborValues( ...
%     xvar, idvar, vup, vdw) は、指定した設計変数だけを変更する。
%   候補行は上側、下側の順に並べ、各方向の行番号を返す。
%
%   入力引数:
%     xvar - 現在の設計変数 [1×nx]
%     idvar - 変更する設計変数の番号（候補なしの場合は空でもよい）
%     vup - 上側の候補値 [nup×1]
%     vdw - 下側の候補値 [ndw×1]
%
%   出力引数:
%     xlist - 上下の候補行 [(nup+ndw)×nx]
%     xup - 上側の候補行 [nup×nx]
%     xdw - 下側の候補行 [ndw×nx]
%     idvlist - 上下方向の行番号（up, dw）

nup = numel(vup);
ndw = numel(vdw);
xlist = repmat(xvar, nup + ndw, 1);
% 候補がない場合も設計変数と同じ列数の0行行列を返す。
if ~isempty(xlist)
  xlist(:, idvar) = [vup; vdw];
end
xup = xlist(1:nup, :);
xdw = xlist(nup + 1:end, :);
idvlist.up = 1:nup;
idvlist.dw = nup + (1:ndw);

return
end