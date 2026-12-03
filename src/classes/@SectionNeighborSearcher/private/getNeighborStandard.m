function [vup, vdw] = getNeighborStandard(obj, value, idvar, vtype)
%getNeighborStandard - 規格値から上下1段の候補を取得する
%
%   [vup, vdw] = getNeighborStandard(obj, value, idvar, vtype) は、
%   対象変数の断面リストから候補値を集め、材料は全選択肢、
%   公称幅と公称断面積は現在値に隣接する上下1段の候補を返す。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     value - 現在の変数値（面積の近傍では材料を含む設計変数）
%     idvar - 変更する設計変数の番号（空なら候補なし）
%     vtype - B・V1・V2を表す変数種別
%
%   出力引数:
%     vup - 上側の候補値 [nup×1]
%     vdw - 下側の候補値 [ndw×1]

vup = zeros(0, 1);
vdw = zeros(0, 1);
if isempty(idvar)
  return
end

% 種別に対応する断面形状と寸法列から対象変数を確認する。
idsec2var = obj.idMapper_.idsec2var;
idsec2shape = obj.idMapper_.idsec2shape;
switch vtype
  case PRM.WFS_B
    istarget = idsec2shape == PRM.WFS;
    idim = PRM.SECDIM_WFS_B;
  case PRM.BRB_V1
    istarget = idsec2shape == PRM.BRB;
    idim = PRM.SECDIM_BRB_V1;
  case PRM.BRB_V2
    istarget = idsec2shape == PRM.BRB;
    idim = PRM.SECDIM_BRB_V2;
end
if all(idsec2var(istarget, idim) ~= idvar)
  return
end
idslist = obj.idMapper_.getIdSlistofVar(idvar);
if isempty(idslist)
  return
end

% リストごとの値を列にそろえ、同じ値をまとめて昇順に並べる。
values = cell(numel(idslist), 1);
for i = 1:numel(idslist)
  switch vtype
    case PRM.WFS_B
      values{i} = obj.standardAccessor_.getNominalB(idslist(i));
    case PRM.BRB_V1
      values{i} = obj.standardAccessor_.getStandardV1(idslist(i));
    case PRM.BRB_V2
      p = obj.standardAccessor_.getBrbProducts(idslist(i));
      sel = istarget & idsec2var(:, idim) == idvar & ...
        obj.idMapper_.idSectionList == idslist(i);
      materials = value(idsec2var(sel, PRM.SECDIM_BRB_V1));
      values{i} = p.Anominal(ismember(p.dimension(:, ...
        PRM.SECLIST_BRB_PRODUCT), materials));
  end
  values{i} = values{i}(:);
end
vset = unique(vertcat(values{:}));
if vtype == PRM.BRB_V1
  % 共通材料はすべての対象リストで選択可能なものに限る。
  for i = 1:numel(values)
    vset = intersect(vset, values{i});
  end
  vup = vset(vset > value);
  vdw = flipud(vset(vset < value));
  return
elseif vtype == PRM.BRB_V2
  value = value(idvar);
  vup = vset(find(vset > value, 1));
  vdw = vset(find(vset < value, 1, 'last'));
  return
end

% 現在値の上下1段を選び、リストの端では片側を空にする。
idst_cur = find(vset == value);
idst_up = idst_cur + 1;
idst_dw = idst_cur - 1;
vup = reshape(vset(idst_up(idst_up <= numel(vset))), [], 1);
vdw = reshape(vset(idst_dw(idst_dw >= 1)), [], 1);

return
end
