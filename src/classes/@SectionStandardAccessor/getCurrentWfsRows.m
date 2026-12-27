function [Hset, rows] = getCurrentWfsRows(obj, idvar)
%getCurrentWfsRows - 共通の呼称せいと代表断面ごとの有効行を返す
%
%   [Hset, rows] = getCurrentWfsRows(obj, idvar) は、同じ梁せい変数を
%   使う全代表断面で選べる呼称せいと規格表の行番号を初回に保存する。
%
%   入力引数:
%     obj   - 断面規格値を管理するオブジェクト
%     idvar - 複数の代表断面が共有する梁せいの変数番号
%
%   出力引数:
%     Hset - 共通の呼称せい [m×1] (mm、昇順)。共通値がなければ空
%     rows - 元の規格表の行番号 {n×m}。行は変数を共有する代表断面の
%            番号順、列はHsetの順に並べる

if numel(obj.currentWfsRowCell_) >= idvar && ...
    ~isempty(obj.currentWfsRowCell_{idvar})
  p = obj.currentWfsRowCell_{idvar};
  Hset = p.Hset;
  rows = p.rows;
  return
end

% 断面リストをまたぐ場合も、同じ変数を使う代表断面をすべて調べる。
mapper = obj.idMapper_;
is_target = mapper.idrepwfs2var(:, PRM.SECDIM_WFS_H) == idvar;
ids = mapper.idrepwfs2sec(is_target);
H = cell(numel(ids), 1);
valid = cell(numel(ids), 1);
for k = 1:numel(ids)
  idsec = mapper.getSectionsWithSameRepresentative(ids(k));
  [dimension, valid{k}] = obj.getValidSectionDimension(idsec);
  H{k} = dimension(:, PRM.SECDIM_WFS_H_NOM);
  if k == 1
    Hset = unique(H{k});
  else
    Hset = intersect(Hset, H{k});
  end
end

% 同じ幅や幅厚比の候補が並ぶ場合も元の規格表で先の行を優先する。
rows = cell(numel(ids), numel(Hset));
for k = 1:numel(ids)
  for j = 1:numel(Hset)
    rows{k, j} = valid{k}(H{k} == Hset(j));
  end
end
p.Hset = Hset;
p.rows = rows;
obj.currentWfsRowCell_{idvar} = p;

return
end
