function position_q = apply_self_weight_position_shear(position_q, ...
  quarter_q, rs, lm, sw, ar, M0)
%apply_self_weight_position_shear - 長期の位置QにS梁自重と仕上を反映する
%
%   position_q = apply_self_weight_position_shear(position_q, ...
%   quarter_q, rs, lm, sw, ar, M0) は、要素の各端から1/4位置のQを求める。
%
%   入力引数:
%     position_q - 位置を直接入力した荷重から求めた長期Q [N]（未入力NaN）
%     quarter_q  - 自重・仕上荷重による1/4位置の固定端応力 [N]
%     rs         - 長期の解析端部応力 [N, N mm]
%     lm         - 要素長 [mm]
%     sw         - 自重・仕上荷重の固定端反力と中央モーメント
%     ar, M0     - 入力荷重の長期固定端反力と中央モーメント
%
%   出力引数:
%     position_q - 自重・仕上荷重を含む長期の1/4位置Q [N]
if all(isnan(quarter_q), 'all')
  return
end

% 他の線材荷重の強軸成分がない要素では、解析端部Qから自重反力を除き、
% 断面位置での自重の固定端応力を加える。節点荷重によるQは一定。
direct = ~isnan(position_q);
selected = ~any(ar(:, [3, 5, 9, 11]), 2) & M0 == 0;
selected = selected & ~direct & ~isnan(quarter_q);
quarter = rs(:, [3, 9]) - sw.ar(:, [3, 9]) + quarter_q;
position_q(selected) = quarter(selected);

% 直接入力端では合計M0と端部Mから換算済みの自重分だけを置き換える。
moment_component = (-sw.ar(:, 5) + sw.ar(:, 11) + 2*sw.M0) ./ lm;
correction = quarter_q - [moment_component, -moment_component];
selected = direct & ~isnan(quarter_q);
position_q(selected) = position_q(selected) + correction(selected);

return
end
