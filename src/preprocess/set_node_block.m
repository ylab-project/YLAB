function [node, isdummy_node] = set_node_block(dbc, com, brace_arbitrary)
%set_node_block - 節点配置とダミー節点の区分を読み込む
%
%   [node, isdummy_node] = set_node_block(dbc, com, brace_arbitrary) は、
%   大梁と柱の配置から節点を作り、同一化、軸振れ、セットバックと節点の
%   移動を反映する。登録されていない層名・軸名と、同じ節点の同じ座標
%   成分を重ねた指定はエラーとする。
%
%   入力引数:
%     dbc - 入力データブロックの読込オブジェクト
%     com - 架構・断面・材料を含む共通データ
%     brace_arbitrary - 任意配置ブレース両端の通り番号（省略可）
%
%   出力引数:
%     node - 節点の位置と代表節点の対応
%     isdummy_node - ダミー節点の論理配列

% 計算の準備
baseline = com.baseline;
story = com.story;
nblx = size(baseline.x,1);
nbly = size(baseline.y,1);
nblz = size(baseline.z,1);
isused_girder = false(nblx, nbly, nblz);
isused_column = false(nblx, nbly, nblz);
isdummy_node = false(nblx, nbly, nblz);

%% 梁で指定された節点の検索
data_girder = dbc.get_data_block('大梁配置');
ng = size(data_girder,1);

% 層名・通り名
story_name = cell(ng,1);
frame_name = cell(ng,1);
coord_name = cell(ng,2);
for i=1:ng
  story_name{i} = tochar(data_girder{i,1});
  frame_name{i} = tochar(data_girder{i,2});
  coord_name(i,:) = tochar(data_girder(i,3:4));
end

% 通り番号・方向
[idx, idy, idz] = find_idxyz_girder(story_name, frame_name, ...
  coord_name, baseline);
for i=1:ng
  for j=1:2
    isused_girder(idx(i,j),idy(i,j),idz(i,j)) = true;
  end
end

%% 柱で指定された節点の検索
data_column = dbc.get_data_block('柱配置');
nc = size(data_column,1);

% 階名・通り名
floor_name = cell(nc,2);
xcoord_name = cell(nc,2);
ycoord_name = cell(nc,2);
for i=1:nc
  floor_name{i,1} = tochar(data_column{i,1});
  floor_name{i,2} = tochar(data_column{i,1});
  if ~ismissing(data_column{i,7})
    floor_name{i,2} = tochar(data_column{i,7});
  end
  xcoord_name{i,1} = tochar(data_column(i,2));
  xcoord_name{i,2} = tochar(data_column(i,2));
  ycoord_name{i,1} = tochar(data_column(i,3));
  ycoord_name{i,2} = tochar(data_column(i,3));
end

% 通り番号・方向
[idx, idy, idz] = find_idxyz_column(floor_name, xcoord_name, ...
  ycoord_name, baseline, story);
for i=1:nc
  for j=1:2
    isused_column(idx(i,j),idy(i,j),idz(i,j)) = true;
  end
end

% 梁か柱で使われている
isused = isused_girder|isused_column;

%% 節点ブロックからダミー指定を読み込み（保持対象の節点）
iskeep_node = false(nblx, nbly, nblz);
[data, csv_row] = dbc.get_data_block('節点');
n = size(data,1);
if n > 0
  names = cellfun(@tochar, data(:,1:3), 'UniformOutput', false);
  check_node_names(names, baseline, csv_row, '節点');
  [idx_, idy_, idz_] = find_idxyz_node(names(:,1), names(:,2:3), baseline);
  for i=1:n
    % 列8にダミー指定（T）がある場合は保持
    if ~ismissing(data{i,8})
      flag = tochar(data{i,8});
      if matches(flag, 'T')
        iskeep_node(idx_(i), idy_(i), idz_(i)) = true;
      end
    end
  end
end
isused = isused | iskeep_node;

%% ダミー層で柱梁がとりつかない節点は削除（保持対象の節点は残す）
isdummy_node(:,:,story.isdummy) = true;
% 柱端に任意配置ブレースが取り付くダミー層の節点を保持する。
if nargin < 3
  brace_arbitrary = set_brace_arbitrary_block(dbc, baseline);
end
id = sub2ind([nblx nbly nblz], brace_arbitrary.idx, ...
  brace_arbitrary.idy, brace_arbitrary.idz);
isdummy_node(id) = false;
isdummy_node = isdummy_node & ~isused_girder & ~iskeep_node;
isused = isused & ~isdummy_node;

%% 実在する節点からたどれる同一化の移動先を登録
[ident, csv_row_ident] = dbc.get_data_block('節点の同一化');
nd = size(ident,1);
if nd > 0
  ident = tochar(ident(:,1:6));
  check_node_names(ident(:,1:3), baseline, csv_row_ident, '節点の同一化');
  check_node_names(ident(:,4:6), baseline, csv_row_ident, '節点の同一化');
  [ix, iy, iz] = find_idxyz_node(ident(:,1), ident(:,2:3), baseline);
  source = sub2ind([nblx nbly nblz], ix, iy, iz);
  [ix, iy, iz] = find_idxyz_node(ident(:,4), ident(:,5:6), baseline);
  dest = sub2ind([nblx nbly nblz], ix, iy, iz);
  % A→B→C の行順に依存せず、Bが生成された後にCも生成する。
  while any(isused(source) & ~isused(dest))
    isused(dest(isused(source))) = true;
  end
  isdummy_node(isused) = false;
end

%% 節点
nnode = sum(reshape(isused,[],1));
xname = cell(nnode,1);
yname = cell(nnode,1);
zname = cell(nnode,1);
idnode = zeros(nblx, nbly, nblz);
idx = zeros(nnode,1);
idy = zeros(nnode,1);
idz = zeros(nnode,1);
idstory = zeros(nnode,1);
idz2story = 1:nblz; idz2story = idz2story(story.idz);
zcoord = com.baseline.z.coord;
zcoord_std = com.baseline.z.coord_standard;

% 節点情報の数え上げ
id = 0;
for k=1:nblz
  for j=1:nbly
    for i=1:nblx
      if isused(i,j,k)
        id = id+1;
        idnode(i,j,k) = id;
        xname(id) = baseline.x.name(i);
        yname(id) = baseline.y.name(j);
        zname(id) = baseline.z.name(k);
        idx(id) = i;
        idy(id) = j;
        idz(id) = k;
        idstory(id) = idz2story(k);
      end
    end
  end
end

%% 節点の同一化
idrep = zeros(nnode,1);
if nd > 0
  idrep = resolve_node_identification(ident, csv_row_ident, ...
    reshape(idnode(source),[],1), reshape(idnode(dest),[],1), nnode);
end

%% 軸振れとセットバック
% 節点ブロックの絶対座標が最終の位置となるよう、先に反映する。
[x, y] = update_xycoord(idx, idy, idstory, baseline);

%% 節点移動
% 節点ブロックの通り番号と層番号は保持指定の読込時に求めている。
% posの3列目は、標準階高による高さからの移動量dzとする。
pos = [x y zeros(nnode,1)];
% 同じ成分の重複時に最初の指定行を示す。空欄は数えず、0は数える。
csv_row_pos = zeros(nnode, 3);
direction = 'XYZ';
rows = {};
for i=1:n
  xyzval = [data{i,4:6}];
  j = ~ismissing(xyzval);
  if ~any(j)
    continue
  end
  % 節点への指定は同一化した後の節点に限る（SS7入力編A.2）。
  id = idnode(idx_(i), idy_(i), idz_(i));
  if id == 0 || idrep(id) > 0
    rows{end+1} = format_csv_row(csv_row(i), names(i,:)); %#ok<AGROW>
    continue
  end
  k = find(j & csv_row_pos(id,:) > 0, 1);
  if ~isempty(k)
    throw_err('Input', 'DuplicateNodeMovement', csv_row_pos(id,k), ...
      csv_row(i), names{i,:}, direction(k));
  end
  csv_row_pos(id,j) = csv_row(i);
  % 入力値を加える基準。7列目は空欄とTが相対座標、Fが絶対座標。
  if matches(tochar(data{i,7}), 'F')
    base = [0 0 -zcoord_std(idz(id))];
  else
    base = [x(id) y(id) 0];
  end
  % 空欄の成分は移動しない。
  pos(id,j) = base(j) + xyzval(j);
end
if ~isempty(rows)
  throw_warn('Input', 'NodeMovementIgnored', strjoin(rows, '、'));
end
x = pos(:,1);
y = pos(:,2);
dz = pos(:,3);
z = zcoord(idz) + dz;

% 節点種別
type = ones(nnode,1)*PRM.NODE_STANDARD;

%% 同一化した節点の位置
% 元の通りと層の番号は部材配置の検索に残す。
z_standard = zcoord_std(idz) + dz;
id = find(idrep > 0);
x(id) = x(idrep(id));
y(id) = y(idrep(id));
z(id) = z(idrep(id));
z_standard(id) = z_standard(idrep(id));
type(id) = PRM.NODE_ABSORBED;
idstory(id) = 0;

% 結果の保存
node = table(xname, yname, zname, x, y, z, z_standard, dz, ...
  idx, idy, idz, type, idstory, idrep);

return
end

function idrep = resolve_node_identification(ident, csv_row, source, ...
  dest, nnode)
%resolve_node_identification - 同一化の移動元ごとに最終移動先を求める
%
%   idrep = resolve_node_identification(ident, csv_row, source, ...
%     dest, nnode) は、連鎖する指定をたどって最終移動先を返す。移動元の
%   節点がない行は警告して無視し、移動先の競合と指定の循環は該当する
%   入力行を示してエラーとする。
%
%   入力引数:
%     ident   - 移動元と移動先の層・X軸・Y軸の名前 {n×6}
%     csv_row - 各行の元CSV行番号 [n×1]
%     source  - 移動元の節点番号 [n×1]（節点がなければ0）
%     dest    - 移動先の節点番号 [n×1]（節点がなければ0）
%     nnode   - 節点数
%
%   出力引数:
%     idrep - 最終移動先の節点番号 [nnode×1]（移動元でなければ0）

n = size(ident,1);
rows = cell(n,1);
for ir = 1:n
  rows{ir} = [format_csv_row(csv_row(ir), ident(ir,1:3)) ' → ' ...
    strjoin(ident(ir,4:6), '/')];
end

% 移動元がなかった行を、移動先の有無とともにまとめて示す。
ids = find(source == 0);
if ~isempty(ids)
  for ir = reshape(ids,1,[])
    if dest(ir) == 0
      rows{ir} = [rows{ir} '（移動先なし）'];
    else
      rows{ir} = [rows{ir} '（移動先あり）'];
    end
  end
  throw_warn('Input', 'NodeIdentificationIgnored', strjoin(rows(ids), ...
    '、'));
end

% 同じ位置から異なる移動先が指定された場合は両方の行を示す。
idrep = zeros(nnode,1);
for ir = reshape(find(source > 0),1,[])
  in = source(ir);
  if idrep(in) ~= 0 && idrep(in) ~= dest(ir)
    throw_err('Input', 'InvalidNodeIdentification', ...
      sprintf('移動先の競合。%s、%s', rows{find(source == in, 1)}, ...
      rows{ir}));
  end
  idrep(in) = dest(ir);
end

for in = find(idrep > 0)'
  jn = idrep(in);
  for ir = 1:n
    if idrep(jn) == 0
      break
    end
    jn = idrep(jn);
  end
  % 指定数を超えても終点に着かない場合、jnは循環の中にある。
  % 循環に入る手前の指定を除き、一周分の入力行を報告する。
  if idrep(jn) ~= 0
    cycle = false(n,1);
    while ~any(cycle & source == jn)
      cycle(source == jn) = true;
      jn = idrep(jn);
    end
    throw_err('Input', 'InvalidNodeIdentification', ...
      ['指定の循環。' strjoin(rows(cycle), '、')]);
  end
  idrep(in) = jn;
end

return
end
