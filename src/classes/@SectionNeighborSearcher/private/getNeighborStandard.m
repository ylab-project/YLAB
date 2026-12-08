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

% 対象変数を使う代表断面ごとに、選べる候補断面の値を集める。
mapper = obj.idMapper_;
switch vtype
  case PRM.WFS_B
    idrep = find(mapper.idrepwfs2var(:, PRM.SECDIM_WFS_B) == idvar);
    idrep2sec = mapper.idrepwfs2sec;
    idim = PRM.SECDIM_WFS_B_NOM;
    current = value;
  case PRM.HSS_D
    idrep = find(mapper.idrephss2var(:, PRM.SECDIM_HSS_D) == idvar);
    idrep2sec = mapper.idrephss2sec;
    idim = PRM.SECDIM_HSS_D;
    current = value;
  case PRM.BRB_V2
    idrep = find(mapper.idrepbrbs2var(:, PRM.SECDIM_BRB_V2) == idvar);
    idrep2sec = mapper.idrepbrbs2sec;
    idrep2material = mapper.idrepbrbs2var(:, PRM.SECDIM_BRB_V1);
    current = value(idvar);
end
values = cell(numel(idrep), 1);
for i = 1:numel(idrep)
  idsec = mapper.getSectionsWithSameRepresentative(idrep2sec(idrep(i)));
  switch vtype
    case {PRM.WFS_B, PRM.HSS_D}
      dimension = obj.standardAccessor_.getValidSectionDimension(idsec);
      values{i} = dimension(:, idim);
    case PRM.BRB_V2
      % 公称断面積は、代表断面の現在の材料に合う製品から集める。
      p = obj.standardAccessor_.getValidBrbProducts(idsec);
      values{i} = p.Anominal(p.dimension(:, PRM.SECLIST_BRB_PRODUCT) == ...
        value(idrep2material(idrep(i))));
  end
end
vset = unique(vertcat(zeros(0, 1), values{:}));

% 現在値より大きい最小値と小さい最大値を選ぶ。現在値が候補の集合に
% ない場合も同じ規則で選び、候補のない方向は空にする。
vup = vset(find(vset > current, 1), :);
vdw = vset(find(vset < current, 1, 'last'), :);

return
end
