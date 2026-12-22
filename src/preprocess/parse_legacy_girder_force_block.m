function element_force = parse_legacy_girder_force_block( ...
  element_force, com)
%parse_legacy_girder_force_block - 従来梁要素荷重を梁の区間へ対応付ける
%
%   element_force = parse_legacy_girder_force_block(element_force, com)
%   は、分割梁の2区間に続けて入力した荷重を順に割り当てる。
%   荷重を取り落とさないよう、指定位置に梁がない行と、未分割の梁に
%   継続を指定した行はエラーとする。
%
%   入力引数:
%     element_force - 正規化した配置指定・継続順・荷重値のテーブル
%     com           - 梁と基準線を持つ解析モデル
%
%   出力引数:
%     element_force - 全体部材番号に解決した線材荷重テーブル

n = height(element_force);
member_girder = com.member.girder;
idmg2m = member_girder.idme;
idsplit = member_girder.idsplit;
is_continued = element_force.is_continued;
story_name = element_force.selector(:, 1);
frame_name = element_force.selector(:, 2);
coord_name = element_force.selector(:, 3:4);
[idx, idy, idz] = find_idxyz_girder(story_name, frame_name, ...
  coord_name, com.baseline);
idmgs = find_idgirder_from_idxyz(idx, idy, idz, member_girder, ...
  [], com.baseline);

% 分割梁の継続行は入力順に区間へ割り当て、入力値をそのまま残す。
idme = zeros(n, 1);
for i = 1:n
  if idme(i) > 0
    continue
  end
  ids = nonzeros(idmgs(i, :));
  if isempty(ids)
    throw_err('Input', 'GirderForceNoTarget', element_force.csv_row(i), ...
      strjoin(element_force.selector(i, :), '/'));
  end
  k = find(idsplit(ids) > 0, 1);
  if numel(ids) > 1 && ~isempty(k)
    if ~is_continued(i)
      error('分割梁に継続列がありません（CSV %d行）', ...
        element_force.csv_row(i));
    end
    % 2区間の梁番号は、通り順で先の区間が小さい。
    idme(i:i+1) = idmg2m(sort([ids(k); idsplit(ids(k))]));
  elseif is_continued(i)
    throw_err('Input', 'GirderForceContNotSplit', ...
      element_force.csv_row(i));
  else
    idme(i) = idmg2m(ids(1));
  end
end

% 入力位置と荷重値を残し、新形式と共通の成分列を追加する。
element_force = removevars(element_force, {'selector', 'is_continued'});
element_force = addvars(element_force, idme, 'Before', 1);
M0y = zeros(n, 1);
M0z = zeros(n, 1);
quarter = nan(n, 4);
wclass = zeros(n, 1);
wusage = zeros(n, 1);
wtype = zeros(n, 1);
element_force = addvars(element_force, M0y, M0z, quarter, wclass, ...
  wusage, wtype, 'After', 'M0');

return
end
