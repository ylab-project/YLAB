function [conhgapsec, Hgapsec] = calc_girder_height_gap_section(H, ...
  idHgap2sec, options)
%calc_girder_height_gap_section - 断面の組ごとに梁せい差の制約値を求める
%
%   [conhgapsec, Hgapsec] = calc_girder_height_gap_section(H,
%   idHgap2sec, options) は、組になる2断面の梁せいの差から制約値を
%   求める。差が tolHgap 以下の組は同じ梁せいとみなし、制約を満たす
%   値にする。
%
%   入力引数:
%     H          - 断面ごとの梁せい [nsec×1] (mm)。公称せいで評価する
%                  場合は公称せい、実寸で評価する場合は実せいを渡す
%     idHgap2sec - 梁せい差を評価する断面番号の組 [ngap×2]
%     options    - 共通オプション（reqHgap: 必要な梁せい差 (mm)、
%                  tolHgap: 同じ梁せいとみなす差 (mm)）
%
%   出力引数:
%     conhgapsec - 制約値 [ngap×1]（1-Hgapsec/reqHgap、正の値が違反）
%     Hgapsec    - 梁せい差 [ngap×1] (mm)。同じ梁せいとみなした組は
%                  reqHgap

% 計算の準備
reqHgap = options.reqHgap;
tolHgap = options.tolHgap;

% 梁せい差の計算
Hgapsec = abs(H(idHgap2sec(:, 1)) - H(idHgap2sec(:, 2)));
Hgapsec(Hgapsec <= tolHgap) = reqHgap;

conhgapsec = 1 - Hgapsec / reqHgap;

return
end
