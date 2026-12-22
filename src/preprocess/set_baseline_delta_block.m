function baseline_delta = set_baseline_delta_block(dbc, com)
%set_baseline_delta_block - 軸振れデータの読み込み
%
%   baseline_delta = set_baseline_delta_block(dbc, com) は、X軸とY軸の
%   交点ごとの移動量を読み込む。登録されていない軸名は、CSV行番号を
%   示してエラーとする。
%
%   入力引数:
%     dbc - 入力データブロックの読込オブジェクト
%     com - 通りと層の名前を含む共通データ
%
%   出力引数:
%     baseline_delta - 通り番号と移動量dx・dy (mm)の表

[data, csv_row] = dbc.get_data_block('軸振れ');
n = size(data,1);

% データ読み取り
names = cellfun(@tochar, data(:,1:2), 'UniformOutput', false);
dx = zeros(n,1);
dy = zeros(n,1);
for i=1:n
  dx(i) = data{i,3};
  dy(i) = data{i,4};
end

% 通り番号の検索
check_node_names(names, com.baseline, csv_row, '軸振れ');
[~, idx] = ismember(names(:,1), com.baseline.x.name);
[~, idy] = ismember(names(:,2), com.baseline.y.name);

% 結果の保存
baseline_delta = table(idx, idy, dx, dy);

return
end
