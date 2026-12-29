function [cxl, cyl, lm] = update_member_cosine(member_girder, ...
  member_column, member_brace, member_horizontal_brace, node)
%update_member_cosine - 部材の方向余弦と部材長を求める
%
%   [cxl, cyl, lm] = update_member_cosine(member_girder, ...
%     member_column, member_brace, member_horizontal_brace, node)
%   は、節点座標と材軸回転角から全体部材番号順に各軸を求める。
%
%   入力引数:
%     member_girder           - 梁の部材情報
%     member_column           - 柱の部材情報
%     member_brace            - 鉛直ブレースの部材情報
%     member_horizontal_brace - 水平ブレースの部材情報
%     node                    - 節点座標 (mm)
%
%   出力引数:
%     cxl - 局所x軸の方向余弦 [nme×3]
%     cyl - 局所y軸の方向余弦 [nme×3]
%     lm  - 部材長 [nme×1] (mm)

% ブレースの材軸回転角は0とする。
idme = [member_girder.idme; member_column.idme; ...
  member_brace.idme; member_horizontal_brace.idme];
idnode1 = [member_girder.idnode1; member_column.idnode1; ...
  member_brace.idnode1; member_horizontal_brace.idnode1];
idnode2 = [member_girder.idnode2; member_column.idnode2; ...
  member_brace.idnode2; member_horizontal_brace.idnode2];
an = zeros(numel(idme), 1);
an(member_girder.idme) = deg2rad(member_girder.angle);
an(member_column.idme) = deg2rad(member_column.angle);

% 種別ごとの並びと全体部材番号が異なる場合も両端を対応させる。
js = zeros(numel(idme), 1);
je = zeros(numel(idme), 1);
js(idme) = idnode1;
je(idme) = idnode2;
[cyl, cxl, lm] = ystar(node.x(js), node.y(js), node.z(js), ...
  node.x(je), node.y(je), node.z(je), an);

% 鉛直ブレースの長さは水平投影長と高低差から求める。
if nargout == 3
  lm(member_brace.idme) = calc_brace_length(member_brace, node);
end

return
end
