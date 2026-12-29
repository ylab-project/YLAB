function [asrbhead, asrbbody] = ...
  write_cell_allowable_stress_ratio_brace(com, result)
%write_cell_allowable_stress_ratio_brace - 鉛直ブレース検定比一覧を作る
%
%   [asrbhead, asrbbody] =
%     write_cell_allowable_stress_ratio_brace(com, result) は、
%   符号ごとに左下りと右下りの軸力の最大検定比を求める。
%
%   入力引数:
%     com    - 共通データ（鉛直ブレースの配置と断面符号）
%     result - 解析結果（部材別・荷重ケース別の検定比から1を引いた値）
%
%   出力引数:
%     asrbhead - 見出し2行目（空欄、左下り、右下り）[1×3]
%     asrbbody - 符号、左下り、右下りの3列 [nrow×3]
%                配置がない側は空欄とし、ブレースがなければ0行とする。

asrbhead = {'','左下り','右下り'};
brace = com.member.brace;
if isempty(brace)
  asrbbody = cell(0, numel(asrbhead));
  return
end

% 通常配置は前処理で決めた左右を使う。任意配置は傾きによらず
% 「左下り」に含める（SS7 出力編 7.1.12「鉛直ブレース」）。
side = brace.idnominal(:, 2);

% SS7は見出しではなく列の位置で左右を判別するため、
% 片側だけの配置でも左下りを第2列、右下りを第3列に固定する。
[labels, ~, irow] = unique(com.section.brace.name(brace.idsecb));
asrbbody = cell(numel(labels), numel(asrbhead));
asrbbody(:, 1) = labels;
for i = 1:numel(labels)
  for j = 1:2
    ib = irow == i & side == j;
    if any(ib)
      % 全部材・全荷重ケースの最大値を検定比に戻し、* は付けない。
      ratio = max(result.bnij(ib, :), [], 'all') + 1;
      asrbbody{i, j+1} = fmt_ratio(ratio, false);
    end
  end
end

return
end
