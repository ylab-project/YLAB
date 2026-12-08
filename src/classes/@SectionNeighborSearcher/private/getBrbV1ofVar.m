function V1set = getBrbV1ofVar(obj, idvar)
%getBrbV1ofVar - 材料の変数で選べる共通の材料IDを取得する
%
%   V1set = getBrbV1ofVar(obj, idvar) は、対象変数を材料に使う
%   座屈拘束ブレースの代表断面ごとに、その代表断面が選べる製品の
%   材料IDを調べ、すべての代表断面に共通する値を返す。
%
%   入力引数:
%     obj   - 断面の近傍を探索するクラス
%     idvar - 材料の設計変数の番号
%
%   出力引数:
%     V1set - 共通の材料ID [n×1]、昇順。対象変数を材料に使う
%             代表断面がない場合と、共通する値がない場合は空

idrepbrbs2sec = obj.idMapper_.idrepbrbs2sec;
is_target = obj.idMapper_.idrepbrbs2var(:, PRM.SECDIM_BRB_V1) == idvar;
V1set = obj.getCommonSectionValues(idrepbrbs2sec(is_target), ...
  PRM.SECLIST_BRB_PRODUCT);

return
end
