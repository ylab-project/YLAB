function products = getCurrentBrbProducts(obj)
%getCurrentBrbProducts - 現在のフェーズで選べる製品を代表断面ごとに返す
%
%   products = getCurrentBrbProducts(obj) は、同じ代表断面の全断面で
%   有効な製品を集める。材料変数を共有する代表断面に共通の材料と
%   材料別の行番号を最初の呼び出しで保存する。
%
%   入力引数:
%     obj - 断面規格値を管理するオブジェクト
%
%   出力引数:
%     products - 代表断面別の製品寸法、公称断面積（cm²）、
%                限界座屈長さ（mm）、元の製品表の行番号、
%                共通の材料と材料別の行番号を格納したセル配列

products = obj.currentBrbProductCell_;
if ~isempty(products)
  return
end

mapper = obj.idMapper_;
ids = mapper.idrepbrbs2sec;
products = cell(numel(ids), 1);
for k = 1:numel(ids)
  idsec = mapper.getSectionsWithSameRepresentative(ids(k));
  [product, rows] = obj.getValidBrbProducts(idsec);
  % 行番号は元の製品表に対応し、材料別の添字は有効製品内を指す。
  p.dimension = product.dimension;
  p.Anominal = product.Anominal;
  p.Lkmax = product.Lkmax;
  p.rows = rows;
  products{k} = p;
end

% 断面リストが異なっても同じ変数を使う全代表断面で材料をそろえる。
idrep2material = mapper.idrepbrbs2var(:, PRM.SECDIM_BRB_V1);
idim = PRM.SECLIST_BRB_PRODUCT;
for idvar = reshape(unique(idrep2material), 1, [])
  idrep = find(idrep2material == idvar);
  allowed = unique(products{idrep(1)}.dimension(:, idim));
  for k = reshape(idrep(2:end), 1, [])
    allowed = intersect(allowed, products{k}.dimension(:, idim));
  end
  if isempty(allowed)
    error('YLAB:Input:BrbMaterial', ...
      '材料変数%dに共通するBRB製品がありません', idvar);
  end

  % 材料の順序は共通だが、該当する製品行は代表断面ごとに異なる。
  for k = reshape(idrep, 1, [])
    material = products{k}.dimension(:, idim);
    products{k}.material = allowed;
    products{k}.indices = cell(numel(allowed), 1);
    for i = 1:numel(allowed)
      products{k}.indices{i} = find(material == allowed(i));
    end
  end
end
obj.currentBrbProductCell_ = products;

return
end
