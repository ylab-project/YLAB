function idmec = countup_column_at_node(idnode_col, idnode_end)
%countup_column_at_node - 梁端の節点に柱端が接続する柱を数え上げる
%
%   idmec = countup_column_at_node(idnode_col, idnode_end) は、
%   柱端の節点が梁端の節点と一致する柱の番号を梁端ごとに並べる。
%
%   入力引数:
%     idnode_col - 柱頭または柱脚の節点番号 [nc×1]
%     idnode_end - 梁端の節点番号 [n×1]
%
%   出力引数:
%     idmec - 接続する柱の番号 [n×k]（昇順に先頭の列から並べ、残りは0）

% 節点ごとに接続する柱を昇順に並べ、梁端の節点の行を取り出す。
nnode = max([idnode_col(:); idnode_end(:); 1]);
nmc_node = zeros(nnode, 1);
idn2mc = zeros(nnode, max([1; accumarray(idnode_col(:), 1, [nnode 1])]));
for ic = 1:numel(idnode_col)
  in = idnode_col(ic);
  nmc_node(in) = nmc_node(in) + 1;
  idn2mc(in, nmc_node(in)) = ic;
end
idmec = idn2mc(idnode_end(:), 1:max([1; nmc_node(idnode_end(:))]));

return
end
