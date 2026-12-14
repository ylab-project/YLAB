function [n, lb_report] = get_stiffening_lb_report( ...
  nominal_girder, ing, lnom)
%get_stiffening_lb_report - 補剛数と左右の横補剛間隔を帳票順に返す
%
%   [n, lb_report] = get_stiffening_lb_report(nominal_girder, ing, ...
%     lnom) は、保有耐力横補剛表とS梁断面算定表の表示に使う
%   補剛間隔を左端から順に並べる。
%
%   入力引数:
%     nominal_girder - 名目梁の補剛区間数と補剛間隔
%     ing            - 名目梁番号
%     lnom           - 名目梁の部材長 (mm)
%
%   出力引数:
%     n         - 補剛数
%     lb_report - 左側1、左側2、右側2、右側1の間隔 [1×4] (mm)

n = max(nominal_girder.nstiff(ing) - 1, 0);
lb_report = nan(1, 4);
lb_report([1 4]) = nominal_girder.stiffening_lb(ing, :);
if n >= 2
  % 左右それぞれ2区間の入力がある場合は右側の順序を反転する。
  lbend_ = nominal_girder.stiffening_lb_end(ing, :);
  if all(~ismissing(lbend_)) && all(lbend_ > 0)
    lb_report(2:3) = lbend_([2 4]);
  else
    % 旧形式の等間隔配置では両端の間隔だけが指定される。
    lb_report(2:3) = lnom / (n + 1);
  end
end

return
end
