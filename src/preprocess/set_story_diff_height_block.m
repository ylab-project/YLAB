function story = set_story_diff_height_block(dbc, story, floor)
%set_story_diff_height_block - 標準階高と梁心の差を読み込む
%
%   story = set_story_diff_height_block(dbc, story, floor) は、
%   標準階高と梁心の差の指定を読み込み、入力した構造階高に対応する
%   各層の梁心の位置を求める。
%
%   入力引数:
%     dbc   - 入力データブロックの読込オブジェクト
%     story - 層データ（下の層から順に並ぶ）
%     floor - 階データ（下の階から順に並ぶ）
%
%   出力引数:
%     story - 次の列を加えた層データ。どちらも梁心が下のとき負とする。
%       diff_height_direct - 標準階高と梁心の差の指定値
%         [nstory×1] (mm)（指定のない層はNaN）
%       delta_height - 各層の基準高さから梁心までの差 [nstory×1] (mm)

diff_height_direct = nan(size(story,1), 1);

% データの読み込み
label = '標準階高と梁心の差';
data = dbc.get_data_block(label);
for i = 1:size(data,1)
  story_name = tochar(data{i,1});
  distance = data{i,2};

  % 層番号の検索
  idx = find(matches(story.name, story_name));
  if isempty(idx)
    dbc.throw_dat_err(label, i, 'Input', 'StoryNotFound', story_name);
  end

  % 符号を反転して格納（SS7: 正 → YLAB内部: 負）
  diff_height_direct(idx) = -distance;
end
story.diff_height_direct = diff_height_direct;

%% 入力した構造階高による梁心の位置
% 構造階高だけでは最下層の梁心が決まらないため、最下層は差の指定値を
% 使う。指定がなければ0とする。
delta_height0 = diff_height_direct(1);
if isnan(delta_height0)
  delta_height0 = 0;
end
story.delta_height = delta_height0 ...
  + calculate_coord(floor.height - floor.standard_height);

return
end
