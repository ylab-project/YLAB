function [condrift, drift_angle, idcolumn, dx, dy, drift_height, ...
  drift_delta_x, drift_delta_y] = eval_interstory_drift( ...
  dispnode, floor_height, lcdir, dmax, idfl2s, idc2n, idn2st, options)
%eval_interstory_drift - 各階の最大層間変形角と制約値を求める
%
%   [condrift, drift_angle, idcolumn, dx, dy, drift_height, ...
%     drift_delta_x, drift_delta_y] = eval_interstory_drift( ...
%     dispnode, floor_height, lcdir, dmax, idfl2s, idc2n, idn2st, ...
%     options) は、加力方向の変形角の絶対値が最大の柱位置を各階で
%   選ぶ。多層にわたる柱は、またがるすべての階で評価する。ブレースの
%   取り付き位置で分割した柱は、分割前の一つの柱として渡す。塔屋は
%   評価から除く。
%
%   入力引数:
%     dispnode - 一次解析の節点変位 [nnode×6×nlc]（mm、rad）
%     floor_height - 分割前の各柱のX・Y方向の階高 [nmc×2]（mm）
%     lcdir - 荷重ケースごとの加力方向 [nlc×1]
%     dmax - 層間変形角の制限値の逆数
%     idfl2s - 階に対応する層番号 [nfl×1]
%     idc2n - 柱の両端の節点番号 [nmc×2]（柱脚、柱頭）
%     idn2st - 節点の層番号 [nnode×1]
%     options - PH階数を含む計算条件
%
%   出力引数:
%     condrift - 地震時の制約値（階ごとに並べた列ベクトル）
%     drift_angle - 符号付き最大層間変形角 [評価階数×nlc]
%     idcolumn - 採用した柱番号 [nfl×nlc]
%     dx, dy - 各柱のX・Y方向の層間変形角 [nmc×nlc]
%     drift_height - 採用した階高 [評価階数×nlc]（mm）
%     drift_delta_x, drift_delta_y - 同位置の層間変位（mm）

% 定数
nlc = size(dispnode, 3);
nfl = length(idfl2s);
nmc = size(idc2n, 1);
nph = options.num_penthouse_floor;
ncalc_floor = nfl - nph;
tie_tolerance = 1e-12;

% 計算の準備
drift_angle = zeros(ncalc_floor, nlc);
idcolumn = zeros(nfl, nlc);
drift_height = zeros(ncalc_floor, nlc);
drift_delta_x = zeros(ncalc_floor, nlc);
drift_delta_y = zeros(ncalc_floor, nlc);

% 柱の下端・上端節点と層番号
bottom_node = idc2n(:, 1);
top_node = idc2n(:, 2);
bottom_story = idn2st(bottom_node);
top_story = idn2st(top_node);

% 各柱位置での層間変位と層間変形角（符号保存） [nmc×nlc]
delta = dispnode(top_node, 1:2, :) - dispnode(bottom_node, 1:2, :);
delta_x = reshape(delta(:, 1, :), nmc, nlc);
delta_y = reshape(delta(:, 2, :), nmc, nlc);
dx = delta_x ./ floor_height(:, 1);
dy = delta_y ./ floor_height(:, 2);

% 荷重ケースごとの最大層間変形角
for ifl = 1:ncalc_floor
  target_story = idfl2s(ifl);
  ids = find(bottom_story < target_story & target_story <= top_story)';
  for ilc = 1:nlc
    switch lcdir(ilc)
      case {PRM.EXP, PRM.EXN}
        idxy = 1;
        angle = dx(:, ilc);
      case {PRM.EYP, PRM.EYN}
        idxy = 2;
        angle = dy(:, ilc);
      otherwise
        continue
    end
    % 変形角の差が許容差以内なら、番号の小さい柱を残す。
    for ic = ids
      if idcolumn(ifl, ilc) == 0 || abs(angle(ic)) ...
          > abs(drift_angle(ifl, ilc)) + tie_tolerance
        drift_angle(ifl, ilc) = angle(ic);
        idcolumn(ifl, ilc) = ic;
        drift_height(ifl, ilc) = floor_height(ic, idxy);
        drift_delta_x(ifl, ilc) = delta_x(ic, ilc);
        drift_delta_y(ifl, ilc) = delta_y(ic, ilc);
      end
    end
  end
end

% 制約関数値に変換（絶対値で評価）
condrift = reshape(abs(drift_angle(:, lcdir > 1)), [], 1) * dmax - 1;

return
end
