function baseline_setback = set_baseline_setback_block(dbc, com)
%set_baseline_setback_block - セットバックデータの読み込み
%
%   baseline_setback = set_baseline_setback_block(dbc, com) は、層ごとの
%   X軸とY軸の交点の移動量を読み込む。登録されていない層名と軸名は、
%   CSV行番号を示してエラーとする。
%
%   入力引数:
%     dbc - 入力データブロックの読込オブジェクト
%     com - 通りと層の名前を含む共通データ
%
%   出力引数:
%     baseline_setback - 層番号、通り番号と移動量dx・dy (mm)の表

[data, csv_row] = dbc.get_data_block('セットバック');
n = size(data,1);

% データ読み取り
names = cellfun(@tochar, data(:,1:3), 'UniformOutput', false);
dx = zeros(n,1);
dy = zeros(n,1);
for i=1:n
  dx(i) = data{i,4};
  dy(i) = data{i,5};
end

% 層番号と通り番号の検索
check_node_names(names, com.baseline, csv_row, 'セットバック');
[idx, idy, idstory] = find_idxyz_node(names(:,1), names(:,2:3), ...
  com.baseline);

% 結果の保存
baseline_setback = table(idstory, idx, idy, dx, dy);

return
end
