function xvar = findNearestXvarofBrb(obj, repbrbs, xvar0, ...
  ~, recalculate_variable)
%findNearestXvarofBrb - 製品から材料と系列の公称断面積を取得する
%
%   xvar = findNearestXvarofBrb(obj, repbrbs, xvar0, options,
%   recalculate_variable) は、共有変数を代表断面から集約する。
%
%   入力引数:
%     repbrbs - 代表断面の製品寸法と製品行番号 [nrepbrbs×7]
%               （製品寸法だけなら3列）
%     xvar0 - 変更前の設計変数 [1×nxvar]（空なら0で初期化）
%     options - 未使用
%     recalculate_variable - 更新する変数のマスク [1×nxvar]
%
%   出力引数:
%     xvar - 材料IDと公称断面積 (cm²) を設定した設計変数 [1×nxvar]

mapper = obj.idMapper_;
if isempty(xvar0)
  xvar = zeros(1, mapper.nxvar);
else
  xvar = xvar0(:)';
end
if nargin < 5
  recalculate_variable = true(1, mapper.nxvar);
end
vars = mapper.idrepbrbs2var(:, 1:2);
if isempty(vars) || ~any(recalculate_variable(vars(:)))
  return
end
lists = mapper.idbrbs2slist(mapper.idrepbrbs2brbs);
values = zeros(size(vars, 1), 2);
range = repmat([-inf inf], size(vars, 1), 1);
idphase = 999;
for k = 1:size(vars, 1)
  % 仮定断面には現在のフェーズ外の製品も指定できる。
  [p, rows] = obj.standardAccessor_.getBrbProducts(lists(k), idphase);
  if size(repbrbs, 2) >= PRM.MAPPED_SECDIM_SECTION
    row = find(rows == repbrbs(k, PRM.MAPPED_SECDIM_SECTION), 1);
  else
    % 製品寸法だけを渡す公開メソッドでも、同じ製品行を特定する。
    row = find(all(p.dimension(:, 1:3) == repbrbs(k, 1:3), 2), 1);
    if isempty(row)
      error('YLAB:Input:BrbProduct', '指定のBRB製品寸法がありません');
    end
  end
  if isempty(row)
    % 仮定断面がない場合は入力の設計変数を使う。
    p = obj.standardAccessor_.getBrbProducts(lists(k));
    materials = unique(p.dimension(:, PRM.SECLIST_BRB_PRODUCT));
    [~, j] = min(abs(materials - repbrbs(k, 1)));
    is_material = p.dimension(:, PRM.SECLIST_BRB_PRODUCT) == materials(j);
    areas = unique(p.Anominal(is_material));
    [~, i] = min(abs(areas - repbrbs(k, 2)));
    values(k, :) = [materials(j), areas(i)];
  else
    material = p.dimension(row, PRM.SECLIST_BRB_PRODUCT);
    area = p.Anominal(row);
    values(k, :) = [material, area];
    if nnz(vars(:, 2) == vars(k, 2)) > 1
      % 現在の候補で同じ系列を再選定できる区間を求める。
      active = obj.standardAccessor_.getBrbProducts(lists(k));
      is_material = active.dimension(:, PRM.SECLIST_BRB_PRODUCT) == ...
        material;
      areas = active.Anominal(is_material);
      lo = max(areas(areas < area));
      hi = min(areas(areas > area));
      if ~isempty(lo)
        range(k, 1) = (lo + area) / 2;
      end
      if ~isempty(hi)
        range(k, 2) = (hi + area) / 2;
      end
    end
  end
end
for dim = 1:2
  for iv = reshape(unique(vars(:, dim)), 1, [])
    if recalculate_variable(iv)
      group = vars(:, dim) == iv;
      v = values(group, dim);
      % 異なる系列の面積を共有する場合は中央の系列値を採る。
      v = sort(v);
      target = v(ceil(numel(v) / 2));
      if dim == 2 && any(v ~= target)
        % 下側の中点は小さい系列に属し、上側の中点はこの系列に属す。
        lo = max(range(group, 1));
        hi = min(range(group, 2));
        same = v(v > lo & v <= hi);
        if ~isempty(same)
          [~, j] = min(abs(same - target));
          target = same(j);
        elseif lo < hi
          % どの系列値も区間内にない場合は境界で同じ製品を復元する。
          target = hi;
        end
      end
      xvar(iv) = target;
    end
  end
end

return
end
