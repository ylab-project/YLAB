function [section, direct] = set_section_direct_block( ...
  dbc, com, section, mtype)
%set_section_direct_block - S梁・S柱の断面性能と配置用断面を読み込む
%
%   [section, direct] = set_section_direct_block(dbc, com, section, ...
%   mtype) は、層・階、符号、添字で識別する固定断面を追加する。
%
%   入力引数:
%     dbc - 入力データブロック
%     com - 層・階と登録材料の情報
%     section - 同じ部材種別の断面表
%     mtype - 梁または柱の部材種別
%
%   出力引数:
%     section - 固定断面を含む断面表。寸法はせい・幅 [mm]
%     direct - A、Aw(X/Y)、I(X/Y)、J、Zp(X/Y) の8値 [mm系]

story = com.story;
if mtype == PRM.GIRDER
  label = 'S梁断面(断面性能)';
  levels = story.name;
else
  label = 'S柱断面(断面性能)';
  levels = story.floor_name;
end
labels = {'Zp(X)', 'Zp(Y)', 'せい・幅'};
data = dbc.get_data_block(label);
n = size(data, 1);
direct = zeros(n, 8);
if n == 0
  return
end

% 配置との照合には通常のS断面と同じ層・階番号と添字を使う。
level = data(:, 1);
[found, idstory] = ismember(level, levels);
if any(~found)
  i = find(~found, 1);
  dbc.throw_dat_err(label, i, 'Input', 'InvalidSectionLevel', ...
    label, level{i});
end
name = data(:, 2);
subindex = cellfun(@make_subindex, data(:, 3), 'UniformOutput', false);
full_name = strcat(subindex, name);
idznominal = story.idnominal(idstory);
id_section_list = zeros(n, 1);
% 断面性能の第4～9列は旧形式でも必須。
direct(:, 1:6) = cell2mat(data(:, 4:9));
i = find(any(~isfinite(direct(:, 1:6)) | direct(:, 1:6) < 0, 2), 1);
if ~isempty(i)
  dbc.throw_dat_err(label, i, 'Input', 'InvalidSectionProperties', ...
    label, full_name{i}, 'A, Aw(X), Aw(Y), I(X), I(Y), J');
end
zp = cell2mat(data(:, 10:11));
material_name = data(:, 12);
[found, idmaterial] = ismember(material_name, com.material.name);
dimension = zeros(n, PRM.MAX_NSVAR);
% 梁は鉛直方向のせいと水平方向の幅、柱は回転前のX・Y寸法。
% 断面性能は直接入力値を使い、寸法からは計算しない。
for i = 1:n
  D = cell2mat(data(i, 13:14));
  % 旧13列の梁はせいだけを読み、幅は0のままにする。
  if mtype == PRM.GIRDER && isnan(D(2))
    D = D(1);
  end
  % 旧9列・12列では寸法を省略。寸法を持たない断面は両方0。
  if ~all(isnan(D))
    if any(~isfinite(D)) || ~(all(D > 0) || all(D == 0))
      dbc.throw_dat_err(label, i, 'Input', 'InvalidSectionProperties', ...
        label, full_name{i}, labels{3});
    end
    dimension(i, 1:numel(D)) = D;
  elseif all(isnan(zp(i, :))) && isempty(material_name{i})
    continue
  end
  j = find(~isfinite(zp(i, :)) | zp(i, :) < 0, 1);
  if ~isempty(j)
    dbc.throw_dat_err(label, i, 'Input', 'InvalidSectionProperties', ...
      label, full_name{i}, labels{j});
  end
  if ~found(i)
    dbc.throw_dat_err(label, i, 'Input', 'InvalidSectionProperties', ...
      label, full_name{i}, ['材料名: ' material_name{i}]);
  end
  direct(i, 7:8) = zp(i, :);
end
type = repmat(PRM.SECPROP_DIRECT, n, 1);
type_name = repmat({'断面性能'}, n, 1);
rank = repmat(PRM.RANK_NONE, n, 1);
idvar = zeros(n, PRM.MAX_NSVAR);
rows = table(name, subindex, full_name, id_section_list, idmaterial, ...
  type, type_name, idstory, idznominal, idvar, dimension, rank);
if mtype == PRM.GIRDER
  rows.story_name = level;
  rows.idz = story.idz(idstory);
  rows.j = nan(n, 1);
  rows.idfloor_factor = zeros(n, 1);
else
  rows.floor_name = level;
end
section = [section; rows];

return
end
