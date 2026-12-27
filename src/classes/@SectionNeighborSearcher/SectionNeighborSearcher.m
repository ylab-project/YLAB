classdef SectionNeighborSearcher < handle
%SectionNeighborSearcher - 設計変数から近傍の断面を選ぶ
%
%   柱と梁の断面を選び、座屈拘束ブレースの製品を座屈長さに応じて
%   選ぶ。近傍探索では同じ設計変数を使う断面の候補を列挙する。
%
%   プロパティ:
%     idHgap2var - 梁せい差評価の変数IDペア [ngap×2]
%     idHgap2sec - 梁せい差評価の断面IDペア [ngap×2]
%     idBrbLengthDim - 座屈長さを再利用するときに照合する寸法の添字
%     options    - オプション構造体（reqHgap, tolHgapを含む）
%
%   参考:
%     SectionManager

properties (SetAccess = private)
  idHgap2var_  % 梁せい差評価の変数IDペア（内部） [ngap×2]
  idHgap2sec_  % 梁せい差評価の断面IDペア（内部） [ngap×2]
  options      % オプション構造体（reqHgap, tolHgapを含む）
  idMapper_    % IDマッピングオブジェクト
  standardAccessor_ % 標準値アクセサオブジェクト
  brbLength_   % 候補の断面別座屈長さを返す関数
  idBrbLengthDim  % BRBの座屈長さの照合に使う断面寸法の線形添字
  isvar_       % 設計変数フラグ [nxvar×1]（偽=固定）
  dimension_   % 全断面のdimension配列（初期化時に設定）

  idvar2wfsCell_   % 変数ID→WFS断面リスト {nxvar×1} cell配列
  idvar2hssCell_   % 変数ID→HSS断面リスト {nxvar×1} cell配列
end

properties (Dependent)
  idHgap2var  % 梁せい差評価の変数IDペア [ngap×2]
  idHgap2sec  % 梁せい差評価の断面IDペア [ngap×2]
  dimension   % 全断面のdimension配列（読み取り専用）
end

methods (Static)
  % 静的メソッド（SectionManagerから移行）
  [upsec, dwsec] = findUpDownWfsThick(secwfs, twortf, seclist, options)
  [upsec, dwsec] = findUpDownHssThick(sechss, seclist, options)
  idsec2slist = getSectionListMapping(secdim)
end

methods
  %% コンストラクタ
  function obj = SectionNeighborSearcher(idHgap2var, idHgap2sec, ...
    options, idMapper, standardAccessor, dimension, brb_length, isvar)
  %SectionNeighborSearcher - 断面の近傍を探索するオブジェクトを作成する
  %
  %   obj = SectionNeighborSearcher(idHgap2var, idHgap2sec, options,
  %     idMapper, standardAccessor, dimension, brb_length, isvar) は、
  %   断面の近傍探索に使う変数と断面の対応を求める。
  %
  %   入力引数:
  %     idHgap2var - 変数IDペア [ngap×2]
  %     idHgap2sec - 断面IDペア [ngap×2]
  %     options    - オプション構造体
  %                  .reqHgap: 要求梁せい差
  %                  .tolHgap: 許容梁せい差
  %     idMapper   - IDマッピングオブジェクト
  %     standardAccessor - 標準値アクセサオブジェクト
  %     dimension  - 全断面のdimension配列
  %     brb_length - 断面ごとの最大座屈長さ (mm) を返す関数。
  %                  生成時に指定できる。省略時は空。
  %                  準備計算ではBRBがあれば柱の分割を確定した後に
  %                  この関数を設定する。
  %     isvar      - 設計変数フラグ [nxvar×1]（偽=固定）。断面選定で
  %                  可変な梁せいと固定した梁せいを区別する。
  %                  省略時は空
  %
  %   出力引数:
  %     obj - 断面の近傍を探索するオブジェクト

  % 引数の設定
  obj.idHgap2var_ = idHgap2var;
  obj.idHgap2sec_ = idHgap2sec;
  obj.options = options;
  obj.idMapper_ = idMapper;
  obj.standardAccessor_ = standardAccessor;
  obj.dimension_ = dimension;
  if nargin >= 7
    obj.brbLength_ = brb_length;
  end
  if nargin >= 8
    obj.isvar_ = isvar;
  end

  % 変数→断面マッピングを事前計算
  obj.computeVariableToSectionMappings();
  
  return
  end
  
  %% Dependentプロパティのgetter
  function val = get.idHgap2var(obj)
    val = obj.idHgap2var_;
  end
  
  function val = get.idHgap2sec(obj)
    val = obj.idHgap2sec_;
  end
  
  function val = get.dimension(obj)
    val = obj.dimension_;
  end
  
  %% 梁せい差計算（断面寸法ベース）
  function [conhgapsec, Hgapsec] = calcHeightGapFromSection(obj, secdim)
  %calcHeightGapFromSection 断面寸法から梁せい差を計算
  %   [conhgapsec, Hgapsec] = calcHeightGapFromSection(obj, secdim) は、
  %   断面寸法から梁せい差と制約値を計算します。
  %
  %   入力引数:
  %     secdim - 断面寸法配列 [nsec×ndim]
  %              第1列が梁せい
  %
  %   出力引数:
  %     conhgapsec - 制約値 [ngap×1]（1-Hgapsec/reqHgap）
  %     Hgapsec    - 梁せい差 [ngap×1]
  
  % 元の関数を呼び出し
  [conhgapsec, Hgapsec] = calc_girder_height_gap_section(...
    secdim(:, 1), obj.idHgap2sec, obj.options);
  
  return
  end
  
end

methods (Access = private)
  %% 変数→断面マッピングの事前計算
  function computeVariableToSectionMappings(obj)
  %computeVariableToSectionMappings 変数→断面マッピングを事前計算
  %   各変数IDに対応するWFS/HSS断面リストを事前計算し、
  %   idvar2wfsCell_およびidvar2hssCell_に格納します。
  
  % 初期化
  nxvar = obj.idMapper_.nxvar;
  obj.idvar2wfsCell_ = cell(nxvar, 1);
  obj.idvar2hssCell_ = cell(nxvar, 1);
  
  % 断面情報取得
  idsec2var = obj.idMapper_.idsec2var;
  idsec2shape = obj.idMapper_.idsec2shape;
  
  % WFS断面の変数マッピング
  isWfs = (idsec2shape == PRM.WFS);
  if any(isWfs)
    % WFS断面の寸法インデックス範囲
    WFS_DIM_RANGE = PRM.SECDIM_WFS_H:PRM.SECDIM_WFS_TF;
    idwfs2x = idsec2var(isWfs, WFS_DIM_RANGE);  % H, B, tw, tf
    idwfs2repwfs = obj.idMapper_.idwfs2repwfs;
    idrepwfs2wfs = obj.idMapper_.idrepwfs2wfs;
    
    % 各次元について処理
    for idim = WFS_DIM_RANGE
      uniqueVars = unique(idwfs2x(:, idim));
      for i = 1:length(uniqueVars)
        idvar = uniqueVars(i);
        if idvar > 0 && idvar <= nxvar
          % この変数IDに対応するWFS断面を計算
          idwfs = unique(idrepwfs2wfs(idwfs2repwfs( ...
            idwfs2x(:,idim) == idvar)));
          obj.idvar2wfsCell_{idvar} = idwfs;
        end
      end
    end
  end
  
  % HSS断面の変数マッピング
  isHss = (idsec2shape == PRM.HSS);
  if any(isHss)
    % HSS断面の寸法インデックス範囲
    HSS_DIM_RANGE = PRM.SECDIM_HSS_D:PRM.SECDIM_HSS_T;
    idhss2x = idsec2var(isHss, HSS_DIM_RANGE);  % D, t
    idhss2rephss = obj.idMapper_.idhss2rephss;
    idrephss2hss = obj.idMapper_.idrephss2hss;
    
    % 各次元について処理
    for idim = HSS_DIM_RANGE
      uniqueVars = unique(idhss2x(:, idim));
      for i = 1:length(uniqueVars)
        idvar = uniqueVars(i);
        if idvar > 0 && idvar <= nxvar
          % この変数IDに対応するHSS断面を計算
          idhss = unique(idrephss2hss(idhss2rephss( ...
            idhss2x(:,idim) == idvar)));
          obj.idvar2hssCell_{idvar} = idhss;
        end
      end
    end
  end
  
  return
  end
end

end
