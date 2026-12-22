function fnode = parse_legacy_nodal_force_block(nodal_force, com)
%parse_legacy_nodal_force_block - 従来節点荷重を作用節点へ加算する
%
%   fnode = parse_legacy_nodal_force_block(nodal_force, com) は、
%   正規化済みの配置指定から節点を検索し、ケース別荷重を加算する。
%   有効な節点がない行は、CSV行番号と指定位置を示してエラーとする。
%
%   入力引数:
%     nodal_force - 配置指定・ケース・6成分・CSV行番号のテーブル
%     com         - 節点と基準線、荷重ケースを持つ解析モデル
%
%   出力引数:
%     fnode - 荷重ケース別の節点荷重 [nnode×6×nlc]

nodal_force.idnode = resolve_idnode_from_names(nodal_force.selector, ...
  nodal_force.csv_row, '節点荷重', com);
fnode = calc_nodal_force_fnode(nodal_force, com.nnode, com.nlc);

return
end
