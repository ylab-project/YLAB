function secdim = apply_initial_brb_sections(secdim, com)
%apply_initial_brb_sections - 仮定断面の製品記号でBRBの製品行を決める
%
%   secdim = apply_initial_brb_sections(secdim, com) は、入力の
%   仮定断面に対応する製品を断面リストの全フェーズから取得する。
%
%   入力引数:
%     secdim - 評価に用いる断面寸法とリスト内の行番号 [nsec×7]
%     com - 断面リストと仮定断面を含む共通データ
%
%   出力引数:
%     secdim - 入力の製品記号を反映した断面寸法 [nsec×7]

brace = com.section.brace;
initial = com.section.initial.brace;
if isempty(initial)
  return
end
for ib = reshape(find(brace.type == PRM.BRB), 1, [])
  k = find(strcmp(initial.name, brace.name{ib}), 1, 'last');
  if isempty(k)
    continue
  end
  isec = brace.idsec(ib);
  idlist = com.secmgr.idSectionList(isec);
  product = com.secmgr.secList.list{idlist};
  symbol = initial.dimension{k};
  rows = find(strcmp(product.symbol, symbol));
  if isempty(rows) && ~contains(symbol, '(')
    % 括弧内の表記を省略した指定も同じ製品記号に対応させる。
    rows = find(startsWith(product.symbol, [symbol '(']));
  end
  if isempty(rows)
    error('YLAB:Input:InitialSectionNotFound', ...
      '仮定断面%sの製品%sが断面リスト%sにありません', ...
      brace.name{ib}, symbol, com.secmgr.secList.name{idlist});
  end
  if numel(unique(product.symbol(rows))) > 1
    error('YLAB:Input:AmbiguousSection', ...
      '仮定断面%sの製品%sに複数の登録記号があります', ...
      brace.name{ib}, symbol);
  end
  % 同じ製品が複数のサブリストにある場合は元の割当を優先する。
  id = secdim(isec, PRM.MAPPED_SECDIM_SECTION);
  if ~ismember(id, rows)
    id = rows(1);
  end
  secdim(isec, 1:4) = product.dimension(id, :);
  secdim(isec, PRM.MAPPED_SECDIM_SLIST) = idlist;
  secdim(isec, PRM.MAPPED_SECDIM_SECTION) = id;
end

return
end
