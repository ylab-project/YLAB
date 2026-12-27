classdef SectionStandardAccessor < handle
% SectionStandardAccessor - 断面規格値アクセサークラス
%
% 断面リストから各寸法の規格値（標準値・呼称寸法）と、断面ごとに
% 選べる候補断面を取得する専門クラス。候補断面の有効断面フラグを
% 保持し、SectionConstraintValidatorが制限の判定結果を書き込む。
%
% 用語の定義:
%   - Standard値（規格実寸法）: 規格で定められた実際の
%     寸法値（例：398mm）
%   - Nominal値（呼称寸法）: 実寸を丸めた寸法（例：H400）
%   - SectionDimension: (H, B, tw, tf)の組み合わせで
%     特定の断面を定義
%
% Properties:
%   idPhase - 現在のフェーズID (デフォルト: 999)
%   validSectionFlagCell - 有効断面フラグ {nlist×1} cell配列
%   currentBrbSelection - 座屈長さを固定して直前に選んだ製品と選定条件
%
% Methods:
%   getNominalH - H形鋼の呼称せいを取得
%   getNominalB - H形鋼の呼称幅を取得
%   getCurrentWfsRows - 共通の呼称せいと規格表の有効行を取得
%   getWfsDimension - 規格表の行番号に対応するH形鋼の寸法取得
%   getStandardTw - H形鋼のtw規格値取得
%   getStandardTf - H形鋼のtf規格値取得
%   getStandardD - HSS断面のD規格値取得
%   getStandardT - HSS断面のt規格値取得
%   getStandardV1 - BRB断面のV1規格値取得
%   getStandardV2 - BRB断面のV2規格値取得
%   getValidSectionDimension - 断面が選べる候補断面の寸法取得
%   getValidBrbProducts - 断面が選べるBRB製品行取得
%   getCurrentBrbProducts - 代表断面別の有効製品と材料別の行番号取得
%   updateBrbSelection - 座屈長さを固定した製品選定の結果を保存
%   extractValidSectionFlags - 有効断面フラグ抽出
%
% 使用例:
%   accessor = SectionStandardAccessor(secList);
%   accessor.idPhase = 1;
%   hValues = accessor.getNominalH(idsList);

properties (Access = private)
  secList_                     % SectionListHandlerへの参照
  idMapper_                    % IdMapperへの参照
  idPhase_                     % 現在のフェーズID
  currentSectionRowCell_       % 現在フェーズの候補断面表の行番号
  validSectionFlagCell_        % 全フェーズの有効性フラグ
  currentValidSectionFlagCell_ % 現在フェーズの有効性フラグ
  currentWfsRowCell_           % 変数別の共通の呼称せいと規格表の行番号
  currentBrbProductCell_       % 代表断面ごとの製品と材料別の行番号
end

properties (SetAccess = private)
  currentBrbSelection  % 代表断面ごとの選定条件、製品寸法と元の行番号
end

properties (Dependent)
  idPhase    % フェーズIDのgetter/setter
  nlist      % 断面リスト数（読み取り専用）
  validSectionFlagCell % 有効断面フラグ全体 {nlist×1} cell配列
end

methods
  %% SectionStandardAccessor
  function obj = SectionStandardAccessor(secList, idMapper, idPhase)
    % コンストラクタ
    %
    % 入力:
    %   secList - SectionListHandlerオブジェクト（必須）
    %   idMapper - IdMapperオブジェクト（getStandardValuesと
    %              getValidSectionDimensionで必要）
    %   idPhase - 初期フェーズID（省略時999）

    if nargin < 1
      error('SectionStandardAccessor:InvalidArgs', ...
        'SectionListHandlerオブジェクトが必要です');
    end
    if nargin < 3
      idPhase = 999;
    end

    obj.secList_ = secList;
    if nargin >= 2
      obj.idMapper_ = idMapper;
    end
    obj.currentSectionRowCell_ = cell(obj.secList_.nlist, 1);
    obj.validSectionFlagCell_ = {};
    obj.idPhase = idPhase;
    return
  end

  %% get.idPhase
  function idPhase = get.idPhase(obj)
    % フェーズIDのgetter
    idPhase = obj.idPhase_;
  end

  %% set.idPhase
  function set.idPhase(obj, idPhase)
    % フェーズIDのsetter
    %
    % 現在フェーズで選べる製品の行番号と有効断面フラグを更新する。
    %
    % 入力:
    %   idPhase - フェーズID（0以上の数値）

    if ~isnumeric(idPhase) || idPhase < 0
      error('SectionStandardAccessor:InvalidIdPhase', ...
        '有効なフェーズID（0以上の数値）が必要です');
    end
    obj.idPhase_ = idPhase;
    for idsList = 1:obj.secList_.nlist
      [~, obj.currentSectionRowCell_{idsList}] = ...
        obj.secList_.getDimension(idsList, idPhase);
    end
    obj.updateValidSectionFlagCell(idPhase);
    return
  end

  %% get.nlist
  function val = get.nlist(obj)
    % 断面リスト数を取得
    %
    % 出力:
    %   val - 断面リスト数（スカラー整数）

    val = obj.secList_.nlist;
    return
  end

  %% get.validSectionFlagCell
  function val = get.validSectionFlagCell(obj)
    % 全フェーズの有効断面フラグを取得
    %
    % 出力:
    %   val - 断面リスト別の有効断面フラグ {nlist×1}
    %         行は全断面（断面番号順）、列は断面リストの候補断面

    val = obj.validSectionFlagCell_;
  end

  %% set.validSectionFlagCell
  function set.validSectionFlagCell(obj, val)
    % 全フェーズの有効断面フラグを設定
    %
    % 現在フェーズの有効断面フラグも同じ内容から更新する。
    %
    % 入力:
    %   val - 断面リスト別の有効断面フラグ {nlist×1}

    obj.validSectionFlagCell_ = val;
    obj.updateValidSectionFlagCell(obj.idPhase_);
  end
end
end
