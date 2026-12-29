function stvals = getStandardValues(obj, xvar, isvar)
%getStandardValues - 設計変数別の有効な規格値を求める
%
%   stvals = getStandardValues(obj, xvar, isvar) は、代表断面ごとに
%   有効な製品から探索対象の変数の候補だけを集める。
%
%   入力引数:
%     obj - 断面規格値の取得オブジェクト
%     xvar - 固定値を反映した初期値 [1×nxvar]
%     isvar - 探索対象の論理配列 [nxvar×1]
%
%   出力引数:
%     stvals - 変数番号順の昇順の候補列 {nxvar×1}（対象外は空）

mapper = obj.idMapper_;
stvals = cell(mapper.nxvar, 1);
for idvar = reshape(find(isvar), 1, [])
  vtype = mapper.idvar2vtype(idvar);
  switch vtype
    case PRM.WFS_H
      stvals{idvar} = obj.getCurrentWfsRows(idvar);
    case {PRM.BRB_V1, PRM.BRB_V2}
      stvals{idvar} = get_brb_values(obj, mapper, idvar, xvar, isvar);
    otherwise
      stvals{idvar} = get_valid_section_values(obj, mapper, idvar, vtype);
  end
end

return
end

function values = get_brb_values(obj, mapper, idvar, xvar, isvar)
%get_brb_values - 共通材料または選択可能な製品の公称断面積を求める
%
%   values = get_brb_values(obj, mapper, idvar, xvar, isvar) は、
%   材料が固定された代表断面ではその材料の製品だけを使う。
%
%   入力引数:
%     obj, mapper - 断面規格と変数の対応
%     idvar - 対象の設計変数番号
%     xvar - 初期値 [1×nxvar]
%     isvar - 探索対象の論理配列 [nxvar×1]
%
%   出力引数:
%     values - 材料番号または公称断面積（cm²）の候補列

products = obj.getCurrentBrbProducts();
ids = mapper.idrepbrbs2var;
if mapper.idvar2vtype(idvar) == PRM.BRB_V1
  k = find(ids(:, PRM.SECDIM_BRB_V1) == idvar, 1);
  values = products{k}.material(:);
  return
end

idrep = find(ids(:, PRM.SECDIM_BRB_V2) == idvar);
areas = cell(numel(idrep), 1);
for k = 1:numel(idrep)
  p = products{idrep(k)};
  iv = ids(idrep(k), PRM.SECDIM_BRB_V1);
  rows = p.indices;
  if ~isvar(iv)
    rows = rows(p.material == xvar(iv));
  end
  a = p.Anominal(vertcat(rows{:}));
  areas{k} = a(:);
end
values = unique(vertcat(areas{:}));

return
end
