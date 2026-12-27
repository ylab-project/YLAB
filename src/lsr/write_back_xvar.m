function xlist = write_back_xvar(sdlist, com, options)
%write_back_xvar - 選定断面から候補ごとの設計変数を書き戻す
%
%   xlist = write_back_xvar(sdlist, com, options) は、選定した断面の
%   寸法を取り出し、固定成分には入力で指定した値を使う。
%
%   入力引数:
%     sdlist - 選定した断面寸法と製品行 [nsec×7×nlist]
%     com - 断面管理と入力設計変数を持つ共通データ
%     options - 断面選定の条件
%
%   出力引数:
%     xlist - 候補順に並べた設計変数 [nlist×nxvar]

xlist = com.secmgr.findNearestXvar(sdlist, options);
isvar = com.design.variable.isvar(:);
nlist = size(sdlist, 3);

% 共有梁せいは実せいから丸め直すと境界で別の呼称になる。
% 候補と変数の組ごとに、製品行が決まった最初の代表断面を使う。
ids = com.secmgr.idrepwfs2sec;
if ~isempty(ids)
  idvar = com.secmgr.idrepwfs2var(:, PRM.SECDIM_WFS_H);
  rows = reshape(sdlist(ids, PRM.MAPPED_SECDIM_SECTION, :), [], nlist);
  [i, j] = find(isvar(idvar) & rows > 0);
  if ~isempty(i)
    [index, first] = unique(sub2ind(size(xlist), j, idvar(i)));
    % 断面番号、候補番号の順に並べ、同じ行のリスト番号と製品行を渡す。
    sections = permute(sdlist(ids, :, :), [1 3 2]);
    sections = reshape(sections, [], size(sdlist, 2));
    k = sub2ind(size(rows), i(first), j(first));
    xlist(index) = com.secmgr.secList.getSelectedHnominal(sections(k, :));
  end
end
fixed = com.design.variable.value(~isvar);
xlist(:, ~isvar) = repmat(fixed(:)', nlist, 1);

return
end
