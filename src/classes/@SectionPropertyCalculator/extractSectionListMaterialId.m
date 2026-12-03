function idmat = extractSectionListMaterialId(obj, idslist, rows)
%extractSectionListMaterialId 断面リスト全体の材料ID配列を取得
%   idmat = extractSectionListMaterialId(obj, idslist, rows) は、
%   指定された断面リストID内の断面の材料ID配列を返します。
%
%   入力引数:
%     idslist - 断面リストID (スカラー整数、1～nlist)
%     rows    - 断面リスト内の行番号 [n×1]。省略時は全行
%
%   出力引数:
%     idmat - 材料ID配列 [n×1]
%
%   例:
%     idmat = calc.extractSectionListMaterialId(3);
%     % 断面リスト3内の全断面の材料ID配列を取得
%
%   参考:
%     extractSectionMaterialId, extractSectionListMaterialF

% 入力チェック
if isempty(obj.secList_)
  error('SectionPropertyCalculator:NotInitialized', ...
    'secListが初期化されていません');
end

if nargin < 3
  rows = (1:numel(obj.secList_.idsublist{idslist}))';
end
if obj.secList_.section_type(idslist) == PRM.BRB
  % 芯材の材料は選んだ製品行からモデルの材料定義に対応付ける。
  product = obj.secList_.list{idslist};
  [~, idmat] = ismember(product.material(rows), obj.material.name);
else
  idmat = obj.secList_.idmaterial(obj.secList_.idsublist{idslist}(rows));
end

return
end
