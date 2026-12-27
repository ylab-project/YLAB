function dimension = getWfsDimension(obj, idsList, rows)
%getWfsDimension - 規格表の行番号からH形鋼の候補寸法を取得する
%
%   dimension = getWfsDimension(obj, idsList, rows) は、共通の呼称せいで
%   選べる行の寸法を元の規格表から取り出す。
%
%   入力引数:
%     obj     - 断面規格値を管理するオブジェクト
%     idsList - 断面リスト番号
%     rows    - 元の規格表の行番号 [n×1]
%
%   出力引数:
%     dimension - H形鋼の実寸法と呼称寸法 [n×7] (mm)

dimension = obj.secList_.dimension_array{idsList}(rows, :);

return
end
