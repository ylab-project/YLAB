function [fnode, fnode_excl] = ...
  parse_additive_nodal_force_block(nodal_force, com)
%parse_additive_nodal_force_block - 追加節点荷重を加算し非計上分を分ける
%
%   [fnode, fnode_excl] = parse_additive_nodal_force_block( ...
%     nodal_force, com) は、同一節点・ケースの入力を順に加算する。
%   2回目以降の荷重は解析へ加え、帳票では非計上分として分離する。
%
%   入力引数:
%     nodal_force - 配置指定・ケース・6成分・CSV行番号を持つ荷重表
%     com         - 基準線と節点、荷重ケースを持つ解析モデル
%
%   出力引数:
%     fnode      - 追加節点荷重の全量 [nnode×6×nlc]
%     fnode_excl - 追加節点荷重の帳票非計上分 [nnode×6×nlc]

nodal_force.idnode = resolve_idnode_from_names(nodal_force.selector, ...
  nodal_force.csv_row, '追加節点荷重', com);
fnode = calc_nodal_force_fnode(nodal_force, com.nnode, com.nlc);

% 節点とケースの組ごとに最初の行を除き、残りを非計上分とする。
[~, ids] = unique([nodal_force.idnode nodal_force.ilc], 'rows', 'stable');
nodal_force(ids, :) = [];
fnode_excl = calc_nodal_force_fnode(nodal_force, com.nnode, com.nlc);

return
end
