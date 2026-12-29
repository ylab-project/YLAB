function [vup, vdw] = getNeighborStandard(obj, value, idvar, vtype)
%getNeighborStandard - 選べる候補断面から上下の候補値を取得する
%
%   [vup, vdw] = getNeighborStandard(obj, value, idvar, vtype) は、
%   対象変数を使う代表断面が選べる候補断面から候補値を集め、材料は
%   現在値以外の全選択肢、幅・外径・公称断面積は現在値の上下で
%   最も近い値を返す。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     value - 現在の変数値（面積の近傍では材料を含む設計変数）
%     idvar - 変更する設計変数の番号（空なら候補なし）
%     vtype - B・D・V1・V2を表す変数種別
%
%   出力引数:
%     vup - 上側の候補値 [nup×1]
%     vdw - 下側の候補値 [ndw×1]

vup = zeros(0, 1);
vdw = zeros(0, 1);
if isempty(idvar)
  return
end

% 材料は、対象変数を使う全代表断面に共通するものだけを候補とする。
if vtype == PRM.BRB_V1
  vset = obj.getBrbV1ofVar(idvar);
  vup = vset(vset > value);
  vdw = flipud(vset(vset < value));
  return
end

if vtype == PRM.BRB_V2
  % 公称断面積は、代表断面の現在の材料に合う製品から集める。
  mapper = obj.idMapper_;
  ids = mapper.idrepbrbs2var;
  idrep = find(ids(:, PRM.SECDIM_BRB_V2) == idvar);
  values = cell(numel(idrep), 1);
  for i = 1:numel(idrep)
    k = idrep(i);
    idsec = mapper.getSectionsWithSameRepresentative( ...
      mapper.idrepbrbs2sec(k));
    p = obj.standardAccessor_.getValidBrbProducts(idsec);
    material = value(ids(k, PRM.SECDIM_BRB_V1));
    values{i} = p.Anominal(p.dimension(:, PRM.SECLIST_BRB_PRODUCT) == ...
      material);
  end
  vset = unique(vertcat(zeros(0, 1), values{:}));
  current = value(idvar);
else
  vset = get_valid_section_values(obj.standardAccessor_, ...
    obj.idMapper_, idvar, vtype);
  current = value;
end

% 現在値より大きい最小値と小さい最大値を選ぶ。現在値が候補の集合に
% ない場合も同じ規則で選び、候補のない方向は空にする。
vup = vset(find(vset > current, 1), :);
vdw = vset(find(vset < current, 1, 'last'), :);

return
end
