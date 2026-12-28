function rows = find_brb_product_rows(product, symbol, name)
%find_brb_product_rows - 仮定断面の製品記号に一致する行を探す
%
%   rows = find_brb_product_rows(product, symbol, name) は、完全一致を
%   優先し、括弧内の番号を省略した場合は同じ製品の行だけを返す。
%
%   入力引数:
%     product - 割り当て先の製品表
%     symbol  - 仮定断面の製品記号
%     name    - ブレースの符号
%
%   出力引数:
%     rows - 一致した行番号。一致しなければ空配列

rows = find(strcmp(product.symbol, symbol));
if isempty(rows) && ~contains(symbol, '(')
  rows = find(startsWith(product.symbol, [symbol '(']));
  if numel(unique(product.symbol(rows))) > 1
    error('YLAB:Input:AmbiguousSection', ...
      '仮定断面%sの製品%sに複数の登録記号があります', name, symbol);
  end
end

return
end
