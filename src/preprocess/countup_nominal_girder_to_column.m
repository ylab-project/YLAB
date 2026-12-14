function [idmec1_lower, idmec1_upper, idmec2_lower, idmec2_upper] = ...
  countup_nominal_girder_to_column(com)
%countup_nominal_girder_to_column - 名目梁端に接続する柱の数え上げ
%
%   [idmec1_lower, idmec1_upper, idmec2_lower, idmec2_upper] = ...
%     countup_nominal_girder_to_column(com) は、名目梁の左端・右端の
%   節点に接続する柱の番号を数え上げる。柱頭が梁端の節点にある柱を
%   下階の柱、柱脚が梁端の節点にある柱を上階の柱とする。柱の番号は
%   昇順に先頭の列から並べ、残りは0とする。
%
%   入力引数:
%     com - 共通オブジェクト（member.column, member.girder,
%       nominal.girder を参照）
%
%   出力引数:
%     idmec1_lower - 左端の下階の柱の番号 [nng×k]
%     idmec1_upper - 左端の上階の柱の番号 [nng×k]
%     idmec2_lower - 右端の下階の柱の番号 [nng×k]
%     idmec2_upper - 右端の上階の柱の番号 [nng×k]

col = com.member.column;
[ng_node1, ng_node2] = get_nominal_girder_end_nodes( ...
  com.member.girder, com.nominal.girder.idmeg);
idmec1_lower = countup_column_at_node(col.idnode2, ng_node1);
idmec1_upper = countup_column_at_node(col.idnode1, ng_node1);
idmec2_lower = countup_column_at_node(col.idnode2, ng_node2);
idmec2_upper = countup_column_at_node(col.idnode1, ng_node2);

return
end
