function nodal = calc_element_nodal_weight(ar, cxl, cyl, lm, idm2n, nnode)
%calc_element_nodal_weight - 完全な端部力から節点重量を算出する
%
%   nodal = calc_element_nodal_weight(ar, cxl, cyl, lm, idm2n, nnode)
%   は、部材ごとの鉛直合力と全モーメントから静力学的に等価な
%   両端重量を求め、節点ごとに加算する。
%
%   入力引数:
%     ar      - 要素座標系の端部力 [nme×12]
%     cxl,cyl - 部材座標系の方向余弦
%     lm      - 部材長 [nme×1]
%     idm2n   - 部材から節点への対応 [nme×2]
%     nnode   - 節点数
%
%   出力引数:
%     nodal - 節点別重量 [nnode×1]
nme = size(ar, 1);
czl = cross(cxl, cyl, 2);
member_weight = zeros(nme, 2);
vertical = [0; 0; 1];
for idme = 1:nme
  if ~any(ar(idme, :))
    continue
  end
  arunit = ar(idme, :)';
  tt = [cxl(idme, :)' cyl(idme, :)' czl(idme, :)'];
  f_i = [tt * arunit(1:3); tt * arunit(4:6)];
  f_j = [tt * arunit(7:9); tt * arunit(10:12)];
  r = lm(idme) * cxl(idme, :)';
  moment_axis = cross(r, vertical);
  axis_norm2 = dot(moment_axis, moment_axis);
  if axis_norm2 == 0
    member_weight(idme, :) = [f_i(3), f_j(3)];
    continue
  end
  total_moment = f_i(4:6) + f_j(4:6) + cross(r, f_j(1:3));
  member_weight(idme, 2) = dot(total_moment, moment_axis) / axis_norm2;
  member_weight(idme, 1) = f_i(3) + f_j(3) - member_weight(idme, 2);
end
nodal = accumarray(idm2n(:), member_weight(:), [nnode, 1]);

return
end
