function Hset = getNominalHofVar(obj, idvar)
%getNominalHofVar - 梁せいの変数で選べる共通の公称せいを取得する
%
%   Hset = getNominalHofVar(obj, idvar) は、対象変数を梁せいに使う
%   H形鋼の代表断面ごとに、その代表断面が選べる候補断面の公称せいを
%   調べ、すべての代表断面に共通する値を返す。
%
%   入力引数:
%     obj   - SectionNeighborSearcherインスタンス
%     idvar - 梁せいの設計変数の番号
%
%   出力引数:
%     Hset - 共通の公称せい [n×1] (mm)、昇順。対象変数を梁せいに
%            使う代表断面がない場合と、共通する値がない場合は空

idrepwfs2sec = obj.idMapper_.idrepwfs2sec;
is_target = obj.idMapper_.idrepwfs2var(:, PRM.SECDIM_WFS_H) == idvar;
Hset = obj.getCommonSectionValues(idrepwfs2sec(is_target), ...
  PRM.SECDIM_WFS_H_NOM);

return
end
