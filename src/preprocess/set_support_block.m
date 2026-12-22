function support = set_support_block(dbc, com)
%set_support_block - 支点の位置と固定条件を読み込む
%
%   support = set_support_block(dbc, com) は、
%   同一化後に有効な節点と固定条件を読み込む。移動元への指定や
%   同じ節点への重複指定は、支点ばねを加える前にエラーとする。
%
%   入力引数:
%     dbc - 入力データブロックの読込オブジェクト
%     com - 架構・断面・材料を含む共通データ
%
%   出力引数:
%     support - 支点節点と固定条件

[data, csv_row] = dbc.get_data_block('支点');
n = size(data,1);

% 層・通り名と固定条件
names = cellfun(@tochar, data(:,1:3), 'UniformOutput', false);
isfixed = false(n,6);
for i=1:n
  isfixed(i,:) = matches(data(i,4:9),'T');
end

% θx,θyの入れ替え
isfixed(:,[4 5]) = isfixed(:,[5 4]);

% 支点ばねが重複しないよう、節点番号を確定した時点で確認する。
idnode = resolve_idnode_from_names(names, csv_row, '支点', com);
for i=1:n
  j = find(idnode(1:i-1) == idnode(i), 1);
  if ~isempty(j)
    throw_err('Input', 'DuplicateSupport', csv_row(j), csv_row(i), ...
      names{i,:});
  end
end
idx = com.node.idx(idnode);
idy = com.node.idy(idnode);
idstory = com.node.idstory(idnode);

% 結果の保存
story_name = names(:,1);
xname = names(:,2);
yname = names(:,3);
support = table(xname, yname, story_name, isfixed, idx, idy, ...
  idstory, idnode);

return
end
