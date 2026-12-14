function section_girder = set_section_rc_girder_block(dbc, com)
%set_section_rc_girder_block - RC梁断面ブロックの読み込み
%
%   section_girder = set_section_rc_girder_block(dbc, com) は、
%   最下層の梁の種別推定に使う応力中心間距離と階番号を求める。
%
%   入力引数:
%     dbc - データブロックコンテナ
%     com - 共通オブジェクト
%
%   出力引数:
%     section_girder - RC梁断面表。jは応力中心間距離 [mm]（不明はNaN）、
%       idfloor_factorは地震時せん断力に掛ける倍率の適用階（対象外は0）
%
%   備考:
%     - RC梁は最適化対象外のためidvar=0。
%     - subindexは添字省略を空のcharとして保持する。

data = dbc.get_data_block('RC梁断面');
n = size(data,1);

% 層名
story_name = cell(n,1);
for i=1:n
  story_name{i} = tochar(data{i,1});
end

% 層・Z通り番号
idstory = zeros(n,1);
for i=1:n
  idstory(i) = find(matches(com.story.name, story_name{i}));
end
idz = com.story.idz(idstory);
idznominal = com.story.idnominal(idstory);

% 符号
name = cell(n,1);
for i=1:n
  name{i} = tochar(data{i,2});
end

% 添字
subindex = cell(n,1);
for i=1:n
  subindex{i} = make_subindex(data{i,3});
end

% 断面リスト
full_name = cell(n,1);
idmaterial = zeros(n,1);
id_section_list = zeros(n,1);
type = zeros(n,1);
type_name = cell(n,1);
for i=1:n
  full_name{i} = [subindex{i} name{i}];
  idmaterial(i) = find(matches(com.material.name, data{i,6}));
  type(i) = PRM.RCRS;
end

% 設計変数番号
mvar = PRM.MAX_NSVAR;
idvar = zeros(n,mvar);

% 寸法指定
dimension = zeros(n,mvar);
for i=1:n
  % b×D(1:2)
  dimension(i,1:2) = [data{i,4} data{i,5}];
  % 荷重剛性用b×D(3:4)
  dimension(i,3:4) = dimension(i,1:2);
  if data{i,7}>0
    dimension(i,3) = data{i,7};
  end
  if data{i,8}>0
    dimension(i,4) = data{i,8};
  end
end

% 最下層のRC梁では実断面のせいから応力中心間距離を求める。
j = nan(n, 1);
idfloor_factor = zeros(n, 1);
ids = find(idznominal == 1 & dimension(:, 2) > PRM.RC_GIRDER_DT);
j(ids) = PRM.RC_GIRDER_J_RATIO * (dimension(ids, 2) - PRM.RC_GIRDER_DT);
for i = reshape(ids, 1, [])
  ifl = find(~com.floor.isdummy & com.floor.idstory > idstory(i), 1);
  if ~isempty(ifl)
    idfloor_factor(i) = ifl;
  end
end

% 部材種別
rank = zeros(n,1);

% 結果の保存
section_girder = table(name, subindex, story_name, full_name, ...
  id_section_list, type_name, idstory, type, idmaterial, idz, ...
  idznominal, idvar, rank, dimension, j, idfloor_factor);

return
end
