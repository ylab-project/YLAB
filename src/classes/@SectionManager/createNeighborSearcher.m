function createNeighborSearcher(secmgr, idHgap2var, idHgap2sec, ...
  options, idMapper, standardAccessor, dimension, brb_length, isvar)
%createNeighborSearcher - 断面の近傍を探索するオブジェクトを作成する
%
%   createNeighborSearcher(secmgr, idHgap2var, idHgap2sec, options,
%     idMapper, standardAccessor, dimension, brb_length, isvar) は、
%   SectionNeighborSearcherのインスタンスを作成し、SectionManagerの
%   neighborSearcherプロパティに設定する。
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
%     brb_length      - 断面ごとの最大座屈長さ (mm) を返す関数。
%                       create_section_managerでは空を渡す。
%                       BRBがあれば準備計算で柱の分割を確定した
%                       後に設定する。
%     isvar           - 設計変数フラグ [nxvar×1]（偽=固定）
%
%   出力引数:
%     なし（secmgrに探索オブジェクトを設定）
%
%   例:
%     secmgr.createNeighborSearcher(idHgap2var, idHgap2sec, options,
%       idMapper, standardAccessor, dimension, brb_length, isvar);

secmgr.neighborSearcher_ = SectionNeighborSearcher(idHgap2var, ...
  idHgap2sec, options, idMapper, standardAccessor, dimension, ...
  brb_length, isvar);

return
end
