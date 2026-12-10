function xvar = write_back_xvar(secdim, com, options)
%write_back_xvar - 選定断面から評価に使う設計変数を書き戻す
%
%   xvar = write_back_xvar(secdim, com, options) は、選定済みの断面の
%   可変寸法を取り出し、固定成分には入力で指定した値を使う。
%
%   入力引数:
%     secdim - 候補の評価に使う断面寸法と製品行 [nsec×7]
%     com - 断面管理と入力設計変数を持つ共通データ
%     options - 断面写像の条件
%
%   出力引数:
%     xvar - 選定断面に対応する設計変数 [1×nxvar]

xvar = com.secmgr.findNearestXvar(secdim, options);
isvar = com.design.variable.isvar(:);
% 共有梁せいは全代表断面で同じ呼称を選定済み。実せいからの丸め直しで
% 境界上の製品を隣の呼称に移さず、選んだ製品行の呼称を使う。
ids = com.secmgr.idrepwfs2sec;
if ~isempty(ids)
  idvar = com.secmgr.idrepwfs2var(:, PRM.SECDIM_WFS_H);
  is_selected = isvar(idvar) & secdim(ids, PRM.MAPPED_SECDIM_SECTION) > 0;
  ids = ids(is_selected);
  [idvar, first] = unique(idvar(is_selected));
  if ~isempty(idvar)
    xvar(idvar) = com.secmgr.secList.getSelectedHnominal( ...
      secdim(ids(first), :));
  end
end
xvar(~isvar) = com.design.variable.value(~isvar);

return
end
