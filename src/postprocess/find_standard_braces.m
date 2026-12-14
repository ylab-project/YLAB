function ids = find_standard_braces(brace, ist)
%find_standard_braces - 指定階の通常配置ブレースを帳票順に返す
%
%   ids = find_standard_braces(brace, ist) は、X方向をY軸・X軸順に、
%   Y方向をX軸・Y軸順に並べる。同じ位置では名目ブレース番号順とする。
%
%   入力引数:
%     brace - 名目ブレースの配置
%     ist   - 出力する階の番号
%
%   出力引数:
%     ids - 帳票に掲載する名目ブレース番号 [n×1]

ids = find(brace.idstory == ist & ...
  brace.type ~= PRM.BRACE_MEMBER_TYPE_ARBITRARY);
ix = brace.idx(ids, 1);
iy = brace.idy(ids, 1);
is_y = brace.idir(ids) == PRM.Y;
sort_key = [is_y, iy, ix, ids];
sort_key(is_y, 2:3) = [ix(is_y), iy(is_y)];
[~, ord] = sortrows(sort_key);
ids = ids(ord);

return
end
