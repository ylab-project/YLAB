function xlist = findNearestXvarofBrb(obj, repbrbs, xlist0, ...
  ~, recalculate_variable)
%findNearestXvarofBrb - 製品から材料と系列の公称断面積を取得する
%
%   xlist = findNearestXvarofBrb(obj, repbrbs, xlist0, options,
%   recalculate_variable) は、代表断面の製品を候補別に集約する。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     repbrbs - 製品寸法と製品行 [nrepbrbs×7×nlist]。寸法だけなら3列
%     xlist0 - 更新前の設計変数。空なら0で初期化する
%     options - 未使用
%     recalculate_variable - 更新する変数の論理配列。省略時は全変数
%
%   出力引数:
%     xlist - 材料IDと公称断面積（cm²）を設定した設計変数 [nlist×nxvar]

mapper = obj.idMapper_;
nlist = size(repbrbs, 3);
if isempty(xlist0)
  xlist = zeros(nlist, mapper.nxvar);
else
  xlist = reshape(xlist0, nlist, []);
end
if nargin < 5
  recalculate_variable = true(1, mapper.nxvar);
end
vars = mapper.idrepbrbs2var(:, 1:2);
if isempty(vars) || ~any(recalculate_variable(vars(:)))
  return
end

% 仮定断面には現在のフェーズ外の製品も指定できる。製品表ごとに
% 元の行番号との対応を一度調べ、全候補の材料と公称断面積を取り出す。
lists = mapper.idbrbs2slist(mapper.idrepbrbs2brbs);
values = zeros(size(vars, 1), 2, nlist);
range = repmat([-inf inf], size(vars, 1), 1, nlist);
for il = reshape(unique(lists), 1, [])
  group = find(lists == il);
  [p, rows] = obj.standardAccessor_.getBrbProducts(il, 999);
  if size(repbrbs, 2) >= PRM.MAPPED_SECDIM_SECTION
    ids = repbrbs(group, PRM.MAPPED_SECDIM_SECTION, :);
    [~, index] = ismember(ids(:), rows);
  else
    % 製品寸法だけを渡す場合も、同じ製品行を特定する。
    dims = permute(repbrbs(group, 1:3, :), [1 3 2]);
    [~, index] = ismember(reshape(dims, [], 3), p.dimension(:, 1:3), ...
      'rows');
    if any(index == 0)
      error('YLAB:Input:BrbProduct', '指定のBRB製品寸法がありません');
    end
  end
  product = [p.dimension(:, PRM.SECLIST_BRB_PRODUCT) p.Anominal];
  selected = zeros(numel(index), 2);
  selected(index > 0, :) = product(index(index > 0), :);

  % 別のリストの代表断面と面積を共有する場合も、隣の系列を調べる。
  idrep = find(cellfun(@numel, mapper.idvar2srep(vars(group, 2))) > 1);
  if ~isempty(idrep) || any(index == 0)
    active = obj.standardAccessor_.getBrbProducts(il);
    material = active.dimension(:, PRM.SECLIST_BRB_PRODUCT);
  end
  if any(index == 0)
    % 製品行のない断面は、材料と目標面積に近い規格値を使う。
    materials = unique(material);
    target = permute(repbrbs(group, :, :), [1 3 2]);
    target = reshape(target, [], size(repbrbs, 2));
    for k = reshape(find(index == 0), 1, [])
      if target(k, PRM.MAPPED_SECDIM_SLIST) == 0
        % 選定対象外の仮定断面は開始フェーズで初めて選定する。
        % 全フェーズの候補に合わせると目標面積が変わり得る。
        selected(k, :) = target(k, 1:2);
        continue
      end
      if ids(k) > 0
        % CHECKで加えた検定用の製品は探索候補には含まれない。
        p = obj.standardAccessor_.getListRecord(target(k, :));
        selected(k, :) = [target(k, 1) p.Anominal];
        continue
      end
      [~, j] = min(abs(materials - target(k, 1)));
      areas = unique(active.Anominal(material == materials(j)));
      [~, i] = min(abs(areas - target(k, 2)));
      selected(k, :) = [materials(j) areas(i)];
    end
  end
  values(group, :, :) = permute(reshape(selected, [], nlist, 2), [1 3 2]);

  % 同じ面積変数を使う製品は、現フェーズの隣の系列との中点まで
  % 同じ製品を復元できる。仮定断面がない行は範囲を制限しない。
  index = reshape(index, [], nlist);
  for i = reshape(idrep, 1, [])
    k = group(i);
    for row = unique(index(i, index(i, :) > 0))
      areas = active.Anominal(material == product(row, 1));
      area = product(row, 2);
      lo = max([-inf; (areas(areas < area) + area) / 2]);
      hi = min([inf; (areas(areas > area) + area) / 2]);
      range(k, 1, index(i, :) == row) = lo;
      range(k, 2, index(i, :) == row) = hi;
    end
  end
end

% 共有変数は代表断面間で集約する。偶数個なら中央の小さい方を採る。
for dim = 1:2
  ids = unique(vars(:, dim));
  for iv = reshape(ids(recalculate_variable(ids)), 1, [])
    group = find(vars(:, dim) == iv);
    v = sort(reshape(values(group, dim, :), [], nlist), 1);
    target = v(ceil(numel(group) / 2), :);
    if dim == 2
      % 共有面積が異なる系列に写る候補だけで、製品を復元できる
      % 共通範囲を調べる。下側の中点は小さい系列に属する。
      for j = find(v(1, :) ~= v(end, :))
        lo = max(range(group, 1, j));
        hi = min(range(group, 2, j));
        same = v(v(:, j) > lo & v(:, j) <= hi, j);
        if ~isempty(same)
          [~, i] = min(abs(same - target(j)));
          target(j) = same(i);
        elseif lo < hi
          target(j) = hi;
        end
      end
    end
    xlist(:, iv) = target(:);
  end
end

return
end
