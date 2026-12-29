function [points, ids] = evaluate_ga_candidates(intx, com, options, ...
  xvar0, stvals)
%evaluate_ga_candidates - 試行内で異なる断面の候補を順位順に並べる
%
%   [points, ids] = evaluate_ga_candidates(intx, com, options, ...
%   xvar0, stvals) は、再評価後の許容判定と目的関数値を使う。
%
%   入力引数:
%     intx - 保存した候補番号 [個体数×探索変数数]
%     com, options - 架構と計算条件
%     xvar0 - 初期値 [1×nxvar]
%     stvals - 変数ごとの候補列 {nxvar×1}
%
%   出力引数:
%     points - 断面と製品行が重複しない評価結果
%     ids - 元の候補行番号 [採用数×1]

xlist = int2x(intx, xvar0, stvals);
ids = find(all(isfinite(xlist), 2));
points = struct([]);
if isempty(ids)
  return
end
% リスト番号と製品行を含む全列で比較し、最初の行を代表にする。
sdlist = cell(numel(ids), 1);
for i = 1:numel(ids)
  sdlist{i} = com.secmgr.findNearestSection(xlist(ids(i), :), options);
end
dims = reshape([sdlist{:}], [], numel(ids))';
[~, first] = unique(dims, 'rows', 'stable');
rows = cell(numel(first), 1);
for i = 1:numel(first)
  rows{i} = evaluate_ga_point(sdlist{first(i)}, com, options);
end
ids = ids(first(~cellfun(@isempty, rows)));
points = [rows{:}];
if isempty(ids)
  return
end

% is_better_lsr_pointと同じく、許容解は目的、違反解は違反量を優先。
f = [points.fval]';
v = [points.maxvio]';
ok = v <= PRM.TOL_MAX_VIOLATION;
keys = [v, f];
keys(ok, :) = keys(ok, [2 1]);
[~, order] = sortrows([~ok, keys, ids]);
ids = ids(order);
points = points(order);

return
end
