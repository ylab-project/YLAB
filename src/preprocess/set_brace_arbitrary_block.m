function brace = set_brace_arbitrary_block(dbc, baseline)
%set_brace_arbitrary_block - 任意配置鉛直ブレースの両端の通り番号を読む
%
%   brace = set_brace_arbitrary_block(dbc, baseline) は、指定された
%   層と構面内の軸から両端を決め、下端、上端の順に並べる。
%
%   入力引数:
%     dbc      - 入力データブロック
%     baseline - 通り・層の登録名
%
%   出力引数:
%     brace - 各配置の通り番号、方向、符号、ブロック内の元の行番号

label = '任意配置鉛直ブレース配置';
data = dbc.get_data_block(label);
n = size(data, 1);
idx = zeros(n, 2);
idy = zeros(n, 2);
idz = zeros(n, 2);
idir = zeros(n, 1);
frame_name = cell(n, 1);
coord_name = cell(n, 2);
section_name = cell(n, 1);
block_row = (1:n)';
for i = 1:n
  frame_name{i} = data{i, 1};
  axis_name = data(i, [3 5]);
  [~, iz] = ismember(data(i, [2 4]), baseline.z.name);
  [isx, ix] = ismember(frame_name(i), baseline.x.name);
  if isx
    idir(i) = PRM.Y;
    [~, ia] = ismember(axis_name, baseline.y.name);
    idx(i, :) = ix;
    idy(i, :) = ia;
  else
    idir(i) = PRM.X;
    [~, iy] = ismember(frame_name(i), baseline.y.name);
    [~, ia] = ismember(axis_name, baseline.x.name);
    idx(i, :) = ia;
    idy(i, :) = iy;
  end
  if any([idx(i, :), idy(i, :), iz] == 0)
    dbc.throw_dat_err(label, i, 'Input', 'InvalidBraceCoordinates');
  end
  if ia(1) == ia(2)
    dbc.throw_dat_err(label, i, 'Input', 'InvalidBraceAxis');
  end
  % 同一層では構面内の軸の登録順で下端を決める。
  order = [1 2];
  if iz(1) > iz(2) || (iz(1) == iz(2) && ia(1) > ia(2))
    order = [2 1];
  end
  idx(i, :) = idx(i, order);
  idy(i, :) = idy(i, order);
  idz(i, :) = iz(order);
  coord_name(i, :) = axis_name(order);
  section_name{i} = data{i, 6};
end
brace = table(idx, idy, idz, idir, frame_name, coord_name, ...
  section_name, block_row);

return
end
