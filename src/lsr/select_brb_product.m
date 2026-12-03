function id = select_brb_product(Anominal, subtype, Lkmax, area, Lk)
%select_brb_product - 芯材の公称断面積と座屈長さから製品行を選ぶ
%
%   id = select_brb_product(Anominal, subtype, Lkmax, area, Lk) は、
%   指定材料で現在のフェーズが許す製品から1行を選ぶ。
%
%   入力引数:
%     Anominal - 候補製品の系列別公称断面積 [n×1] (cm²)
%     subtype - 各製品のサブ番号 [n×1]
%     Lkmax - 各製品の限界座屈長さ [n×1] (mm)
%     area - 目標断面積 (cm²)
%     Lk - 同一製品を割り当てる部材群の最大座屈長さ (mm)
%
%   出力引数:
%     id - 候補配列の行番号

% 目標に等距離の系列がある場合は小さい公称断面積を採る。
distance = abs(Anominal - area);
nearest = min(Anominal(distance == min(distance)));
series = find(Anominal == nearest);
eligible = series(Lk <= Lkmax(series));
if isempty(eligible)
  % 同じ系列で最も長い部材に対応する製品を違反付きで評価する。
  eligible = series(Lkmax(series) == max(Lkmax(series)));
end
[~, i] = min(subtype(eligible));
id = eligible(i);

return
end
