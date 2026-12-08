function createNeighborSearcher(secmgr, idHgap2var, idHgap2sec, ...
  options, idMapper, standardAccessor, dimension, brb_length, isvar)
%createNeighborSearcher SectionNeighborSearcherインスタンスを作成・初期化
%   createNeighborSearcher(secmgr, idHgap2var, idHgap2sec, options,
%     idMapper, standardAccessor, dimension, brb_length, isvar) は、
%   SectionNeighborSearcherのインスタンスを作成し、SectionManagerの
%   neighborSearcherプロパティに設定します。
%
%   入力引数:
%     secmgr          - SectionManagerオブジェクト
%     idHgap2var      - 変数IDペア [ngap×2]
%     idHgap2sec      - 断面IDペア [ngap×2]
%     options         - オプション構造体
%                       .reqHgap: 要求梁せい差
%                       .tolHgap: 許容梁せい差
%     idMapper        - IDマッピングオブジェクト
%     standardAccessor - 標準値アクセサオブジェクト
%     dimension       - 全断面のdimension配列
%     brb_length      - 断面寸法から断面別の最大座屈長さを返す関数。
%                       BRBがない場合は空
%     isvar           - 設計変数フラグ [nxvar×1]（偽=固定）
%
%   例:
%     secmgr.createNeighborSearcher(idHgap2var, idHgap2sec, options,
%       idMapper, standardAccessor, dimension, brb_length, isvar);

secmgr.neighborSearcher_ = SectionNeighborSearcher(idHgap2var, ...
  idHgap2sec, options, idMapper, standardAccessor, dimension, ...
  brb_length, isvar);

return
end
