function flex_diaphragm = set_flexible_diaphragm_block(dbc, com)
%set_flexible_diaphragm_block - 剛床仮定を解除する節点を読み込む
%
%   flex_diaphragm = set_flexible_diaphragm_block(dbc, com) は、
%   層名と軸名を確認し、同一化後に有効な節点を求める。
%   5列目がFの行は解除しない。空欄は既定値のTとみなす。
%   対象の節点がない行は警告して無視する。
%
%   入力引数:
%     dbc - 入力データブロックの読込オブジェクト
%     com - 架構・断面・材料を含む共通データ
%
%   出力引数:
%     flex_diaphragm - 剛床仮定を解除する節点の情報

[data, csv_row] = dbc.get_data_block('剛床仮定の解除');
n = size(data,1);

% 未登録の名前は誤記として停止し、節点のない位置はまとめて通知する。
names = cellfun(@tochar, data(:,1:3), 'UniformOutput', false);
check_node_names(names, com.baseline, csv_row, '剛床仮定の解除');
isflex = true(n,1);
idnode = zeros(n,1);
rows = {};
for i=1:n
  isflex(i) = ~matches(tochar(data{i,5}), 'F');
  idnode(i) = find_idnode_from_names(names{i,:}, com);
  if isflex(i) && idnode(i) == 0
    rows{end+1} = format_csv_row(csv_row(i), names(i,:)); %#ok<AGROW>
  end
end
if ~isempty(rows)
  throw_warn('Input', 'FlexibleDiaphragmIgnored', strjoin(rows, '、'));
end

% 結果の保存
ids = find(isflex & idnode > 0);
isflex = isflex(ids);
idnode = idnode(ids);
story_name = names(ids,1);
xname = names(ids,2);
yname = names(ids,3);
idx = com.node.idx(idnode);
idy = com.node.idy(idnode);
idstory = com.node.idstory(idnode);
flex_diaphragm = table(xname, yname, story_name, isflex, ...
  idx, idy, idstory, idnode);

return
end
