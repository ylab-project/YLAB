function updateBrbSelection(obj, key, repbrbs, selected)
%updateBrbSelection - 座屈長さを固定して選んだ製品と選定条件を保存する
%
%   updateBrbSelection(obj, key, repbrbs, selected) は、次の予測で
%   選定条件が同じ代表断面の製品を再利用するため、直前の結果を更新する。
%
%   入力引数:
%     obj - 断面規格値を管理するオブジェクト
%     key - 材料ID、目標公称断面積（cm²）、最大座屈長さ（mm）
%           [nrepbrbs×3]
%     repbrbs - 選定した製品の寸法 [nrepbrbs×4]
%     selected - 元の製品表の行番号 [nrepbrbs×1]
%
%   出力引数:
%     なし（現在のフェーズの選定結果を更新）

obj.currentBrbSelection = struct('key', key, 'dimension', repbrbs, ...
  'rows', selected);

return
end
