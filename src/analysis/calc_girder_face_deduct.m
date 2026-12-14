function [face_deduct_axis, face_deduct_horizontal, axis_factor] = ...
  calc_girder_face_deduct(face_dimension_x, face_dimension_y, cxl, angle)
%calc_girder_face_deduct - 梁端柱面寸法から軸方向控除を算出
%
%   [face_deduct_axis, face_deduct_horizontal, axis_factor] =
%     calc_girder_face_deduct(face_dimension_x, face_dimension_y,
%     cxl, angle) は、接続柱のX・Y方向の外形寸法から、水平投影面で
%     柱心から柱面へ到達する距離と梁軸方向の控除長さを算出する。
%     柱の外形は柱心を中心とする矩形とみなし、梁の水平方向で
%     X面・Y面のうち先に到達する面までの距離
%     min(Dx/(2|cx|), Dy/(2|cy|)) を柱面到達距離とする。
%
%   入力引数:
%     face_dimension_x - 柱の回転前のX方向寸法 [nmeg×n]
%     face_dimension_y - 柱の回転前のY方向寸法 [nmeg×n]
%     cxl - 梁軸方向余弦 [nmeg×3]
%     angle - 各柱の回転角 [nmeg×n] (度、反時計回りが正、既定値0)
%       nは照合する柱の数または左右の梁端数。
%
%   出力引数:
%     face_deduct_axis       - 梁軸方向の柱面控除 [nmeg×n]
%     face_deduct_horizontal - 水平投影面の柱面到達距離 [nmeg×n]
%     axis_factor            - 水平投影長から梁軸長への換算係数 [nmeg×1]

nmeg = size(face_dimension_x, 1);
face_deduct_horizontal = zeros(size(face_dimension_x));
if nargin < 4
  angle = zeros(size(face_dimension_x));
end

horizontal_norm = sqrt(cxl(:, 1).^2 + cxl(:, 2).^2);
axis_factor = ones(nmeg, 1);
is_horizontal_axis = horizontal_norm >= PRM.TOL_DIR;
axis_factor(is_horizontal_axis) = 1 ./ horizontal_norm(is_horizontal_axis);

% 柱の回転前の座標系に梁の水平単位ベクトルを戻す。
cxh = cxl(:, 1) .* axis_factor;
cyh = cxl(:, 2) .* axis_factor;
c = cosd(angle);
s = sind(angle);
cx = abs(cxh .* c + cyh .* s);
cy = abs(cyh .* c - cxh .* s);

for ig = 1:nmeg
  for iend = 1:size(face_dimension_x, 2)
    Dx = face_dimension_x(ig, iend);
    Dy = face_dimension_y(ig, iend);
    if ~is_horizontal_axis(ig)
      % 水平成分のない部材は方向を定めず、大きい方の半幅とする
      face_deduct_horizontal(ig, iend) = max(Dx, Dy) / 2;
    elseif cy(ig, iend) < PRM.TOL_DIR
      % X軸に沿う梁はX面まで
      face_deduct_horizontal(ig, iend) = Dx / 2;
    elseif cx(ig, iend) < PRM.TOL_DIR
      % Y軸に沿う梁はY面まで
      face_deduct_horizontal(ig, iend) = Dy / 2;
    else
      % 斜め梁は柱心を中心とする矩形のX面・Y面のうち先に到達する
      % 面まで
      tx = (Dx / 2) / cx(ig, iend);
      ty = (Dy / 2) / cy(ig, iend);
      face_deduct_horizontal(ig, iend) = min(tx, ty);
    end
  end
end

% 軸方向控除 = 水平投影控除 × 軸換算係数（列方向は暗黙拡張）
face_deduct_axis = face_deduct_horizontal .* axis_factor;

return
end
