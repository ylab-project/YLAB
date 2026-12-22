function [x, y] = update_xycoord(idx, idy, idstory, baseline)
%update_xycoord - 軸振れとセットバックを反映した節点座標を求める
%
%   [x, y] = update_xycoord(idx, idy, idstory, baseline) は、通りの
%   座標に軸振れとセットバックの移動量を加える。
%
%   入力引数:
%     idx, idy - 節点の通り番号 [nnode×1]
%     idstory  - 節点の層番号 [nnode×1]
%     baseline - 通りの座標と、軸振れ・セットバックの指定
%
%   出力引数:
%     x, y - 節点のX・Y座標 [nnode×1] (mm)

x = baseline.x.coord(idx);
y = baseline.y.coord(idy);

% 軸振れ
delta = baseline.delta;
for i = 1:size(delta,1)
  istarget = idx == delta.idx(i) & idy == delta.idy(i);
  x(istarget) = x(istarget) + delta.dx(i);
  y(istarget) = y(istarget) + delta.dy(i);
end

% セットバック
setback = baseline.setback;
for i = 1:size(setback,1)
  istarget = idx == setback.idx(i) & idy == setback.idy(i) & ...
    idstory == setback.idstory(i);
  x(istarget) = x(istarget) + setback.dx(i);
  y(istarget) = y(istarget) + setback.dy(i);
end

return
end
