function [idmec1_lower, idmec1_upper, idmec2_lower, idmec2_upper] = ...
  countup_nominal_girder_to_column(com)
%countup_nominal_girder_to_column - 名目梁端に接続する柱の数え上げ
%
%   [idmec1_lower, idmec1_upper, idmec2_lower, idmec2_upper] = ...
%     countup_nominal_girder_to_column(com) は、名目梁の左端・右端の
%   節点に接続する柱の番号を数え上げる。柱頭が梁端の節点にある柱を
%   下階の柱、柱脚が梁端の節点にある柱を上階の柱とする。
%
%   入力引数:
%     com - 共通オブジェクト（member.column, member.girder,
%       nominal.girder を参照）
%
%   出力引数:
%     idmec1_lower - 左端の下階の柱の番号 [nng×k]（左詰め、余りは0）
%     idmec1_upper - 左端の上階の柱の番号 [nng×k]（左詰め、余りは0）
%     idmec2_lower - 右端の下階の柱の番号 [nng×k]（左詰め、余りは0）
%     idmec2_upper - 右端の上階の柱の番号 [nng×k]（左詰め、余りは0）

col = com.member.column;
[ng_node1, ng_node2] = get_nominal_girder_end_nodes( ...
  com.member.girder, com.nominal.girder.idmeg);
idmec1_lower = countup_column_at_node(col.idnode2, ng_node1);
idmec1_upper = countup_column_at_node(col.idnode1, ng_node1);
idmec2_lower = countup_column_at_node(col.idnode2, ng_node2);
idmec2_upper = countup_column_at_node(col.idnode1, ng_node2);

return
end

function idmec = countup_column_at_node(idnode_col, idnode_end)
%countup_column_at_node - 梁端の節点に柱端が接続する柱の数え上げ
%
%   idmec = countup_column_at_node(idnode_col, idnode_end) は、
%   柱端の節点が梁端の節点と一致する柱の番号を梁端ごとに並べる。
%
%   入力引数:
%     idnode_col - 柱頭または柱脚の節点番号 [nc×1]
%     idnode_end - 名目梁端の節点番号 [nng×1]
%
%   出力引数:
%     idmec - 接続する柱の番号 [nng×k]（昇順に左詰め、余りは0）

is_connected = idnode_end(:) == idnode_col(:)';

% 接続する柱の番号を梁端ごとに左詰めで並べる
nng = numel(idnode_end);
ncol = max([1; sum(is_connected, 2)]);
idmec = zeros(nng, ncol);
for ing = find(any(is_connected, 2))'
  ic = find(is_connected(ing, :));
  idmec(ing, 1:numel(ic)) = ic;
end

return
end
