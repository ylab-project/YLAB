classdef PRM
  % PRM プロジェクト共通パラメータ定義
  %
  % YLABシステム全体で使用される定数・パラメータを定義する。
  % 断面種別、部材種別、物理定数、終了コード等を一元管理。
  %
  % Example:
  %   if sectionType == PRM.WFS
  %     % H形鋼の処理
  %   end
  %
  % See also: SectionManager, SectionPropertyCalculator
  
  properties(Constant)
    %% 入力ブロック定義
    DATA_DEFINITIONS = { ...
      '基本事項', ''; ...
      '構造計算条件', ''; ...
      '最適化条件', ''; ...
      '制約条件', ''; ...
      '部材群種別制約の個別指定', 'CCDD'; ...
      '出力制御', ''; ...
      '材料', ''; ...
      '断面リスト', ''; ...
      '柱脚リスト', ''; ...
      '軸X', ''; ...
      '軸Y', ''; ...
      '層', ''; ...
      'スパンX方向', ''; ...
      'スパンY方向', ''; ...
      '階', ''; ...
      '標準階高と梁心の差', ''; ...
      '剛床仮定の解除', ''; ...
      '節点', ''; ...
      '支点', ''; ...
      '部材の寄り', ''; ...
      '柱の寄り', ''; ...
      '大梁の寄り', ''; ...
      '軸振れ', ''; ...
      'セットバック', ''; ...
      '大梁のレベル調整', ''; ...
      '節点の同一化', ''; ...
      '設計変数', 'CCDDD'; ...
      '梁せい分布除外', ''; ...
      '柱外径差制限の除外', ''; ...
      'S梁断面', ''; ...
      'S柱断面', ''; ...
      'S梁断面(断面性能)', 'CCCDDDDDDDDCDD'; ...
      'S柱断面(断面性能)', 'CCCDDDDDDDDCDD'; ...
      'RC梁断面', 'CCCDDCDD'; ...
      'RC柱断面', ''; ...
      'メーカー製柱脚断面', ''; ...
      '鉛直ブレース断面（鋼材）', ''; ...
      '鉛直ブレース断面（メーカー製品）', ''; ...
      '鉛直ブレース断面（引張ブレース）', ''; ...
      '水平ブレース断面', ''; ...
      'S梁断面(仮定)', ''; ...
      'S柱断面(仮定)', ''; ...
      '鉛直ブレース断面（鋼材）(仮定)', ''; ...
      '鉛直ブレース断面（メーカー製品）(仮定)', ''; ...
      '大梁配置', ''; ...
      '柱配置', ''; ...
      '鉛直ブレース配置', ''; ...
      '任意配置鉛直ブレース配置', 'CCCCCC'; ...
      '水平ブレース配置', ''; ...
      '梁の結合状態', 'CCCCDDDD'; ...
      '梁の結合状態(指定)', 'CCCCDDDD'; ...
      '柱の結合状態', 'CCCDDDD'; ...
      '柱の結合状態(指定)', 'CCCDDDD'; ...
      '柱の剛域', ''; ...
      '梁の横補剛', 'CCCCCDDDDDDDD'; ...
      '柱の座屈長さ係数', ''; ...
      '通し柱', ''; ...
      '通し梁', ''; ...
      'スラブ協力幅', ''; ...
      '柱の剛度増減率', ''; ...
      '梁の剛度増減率', 'CCCCCCCDD'; ...
      '梁の捩り剛性増減率', ''; ...
      '柱の捩り剛性増減率', ''; ...
      '断面算定の省略（梁符号毎）', ''; ...
      '断面算定の省略（柱符号毎）', ''; ...
      '荷重ケース', ''; ...
      '節点荷重', ''; ...
      '地震力作用位置の直接入力', ''; ...
      '追加節点荷重', ''; ...
      '要素荷重(梁)', 'CCCCCCCDDDDDDDDDDDDDDDDDC'; ...
      '要素荷重(柱)', 'CCCCCCDDDDDDDDDDDDC'; ...
      '片持梁配置', 'CCCCCDDD'; ...
      '要素荷重(片持梁)', 'CCCCCCCCDDDD'; ...
      '応力計算用特殊荷重(梁)', 'CCCCCDDDDDDDDDDDDDDDDDC'; ...
      '応力計算用特殊荷重(柱)', 'CCCCDDDDDDDDDDDDDDC'; ...
      '応力計算用特殊荷重(節点)', 'CCCCDDDDDD'; ...
      '梁要素荷重', ''; ...
      }

    %% 座標・方向
    X = 1;                % X方向
    Y = 2;                % Y方向  
    Z = 3;                % Z方向
    XY = 12;              % XY方向(45度方向)
    TOL_DIR = 0.01;       % 方向判定用許容差
    TOL_FORCE_N = 1000;   % 力・軸力判定用許容差 [N]
    TOL_LENGTH_MM = 1e-6; % 長さの丸め誤差の許容差 [mm]
    TOL_IGNORED_MOMENT_NMM = 1e-6  % 無視モーメント警告 [N.mm]
    % 剛性・外力の相殺前の絶対値和に乗じる丸め誤差の許容比
    TOL_DOF_ROUNDOFF = 100 * eps
    % 尺度調整後のMINRESと元の釣り合い式の相対残差
    TOL_MINRES = 1e-8
    MAX_ITER_MINRES = 200  % 初回と残差補正のそれぞれの反復上限

    %% 節点種別
    SUPPORT = 100         % 支点節点

    %% 鋼種
    GRADE_SS = 1
    GRADE_SN = 2
    GRADE_SM = 3

    %% 部材種別
    COLUMN = 1            % 柱
    GIRDER = 2            % 梁
    BRACE  = 3            % ブレース
    HORIZONTAL_BRACE = 4  % 水平ブレース

    % 断面種別（梁/柱）
    WFS  = 10   % Ｈ形鋼
    HSS  = 20   % 角形鋼管
    HSR  = 30   % 円形鋼管
    SECPROP_DIRECT = 40 % 断面性能を直接入力するS梁・S柱
    RCRS = 50   % ＲＣ矩形断面
    % 断面種別（柱用Ｈ形鋼。強軸の向きで区別する）
    CWFS  = 12  % 柱Ｈ形鋼・Ｘ方向強軸
    CWFSI = 13  % 柱Ｈ形鋼・Ｙ方向強軸
    % 断面種別（ブレース鋼材）
    BWFS = 11   % ブレースＨ形鋼
    BHSS = 21   % ブレース角形鋼管
    BHSR = 31   % ブレース円形鋼管
    BRB  = 101  % 座屈拘束ブレース
    HBR  = 110  % 水平ブレース
    TB   = 120  % 引張ブレース
    OTS  = 999  % その他

    % 柱脚
    CB_DIRECT = 71 % 柱脚：剛性指定
    CB_LIST = 72 % 柱脚：柱脚リスト

    % 変数種別番号
    MAX_NVAR = 1000; % 最大変数次元
    MAX_NSVAR = 4;  % 1断面の最大変数次元
    MAPPED_SECDIM_NCOL = 7;  % 写像済み断面寸法の列数
    MAPPED_SECDIM_SLIST = 6; % 写像済み断面リストID列
    MAPPED_SECDIM_SECTION = 7; % 写像済み断面ID列

    %% H形鋼変数
    WFS_H = 201           % せい(H)
    WFS_B = 202           % 幅(B)
    WFS_TW = 203          % ウェブ厚(tw)
    WFS_TF = 204          % フランジ厚(tf)

    %% 角形鋼管変数
    HSS_D = 205           % 外径(D)
    HSS_T = 206           % 板厚(t)

    %% 円形鋼管変数
    HSR_D = 207           % 外径(D)
    HSR_T = 208           % 板厚(t)

    %% 座屈拘束ブレース変数
    % UBBの場合: V1=製品種別ID, V2=公称断面積, V3=枝番, V4=新旧番号
    BRB_SOLUTION_FORMAT = 'YLAB-BRB-material-area-v1'
    BRB_V1 = 301          % 芯材の材料に対応する製品種別ID
    BRB_V2 = 302          % 系列の公称断面積 (cm²)
    BRB_V3 = 303          % 枝番
    BRB_V4 = 304          % 新旧番号

    %% 引張ブレース形状コード
    TB_L   = 1211         % 山形鋼
    TB_2L  = 1212         % 2山形鋼
    TB_2LP = 1213         % 2山形鋼（並列）
    TB_C   = 1221         % 溝形鋼
    TB_2C  = 1222         % 2溝形鋼
    TB_TB  = 1231         % ターンバックル
    TB_FB  = 1241         % 平鋼

    %% secdim配列の列インデックス（WFS断面用）
    % WFS断面のsecdim配列は7列構成
    SECDIM_WFS_H = 1      % H実寸法
    SECDIM_WFS_B = 2      % B実寸法
    SECDIM_WFS_TW = 3     % tw実寸法
    SECDIM_WFS_TF = 4     % tf実寸法
    SECDIM_WFS_H_NOM = 6  % 呼称せい
    SECDIM_WFS_B_NOM = 7  % 呼称幅
    
    %% secdim配列の列インデックス（HSS断面用）
    SECDIM_HSS_D = 1      % D実寸法
    SECDIM_HSS_T = 2      % t実寸法
    
    %% secdim配列の列インデックス（HSR断面用）
    SECDIM_HSR_D = 1      % D実寸法
    SECDIM_HSR_T = 2      % t実寸法
    
    %% secdim配列の列インデックス（BRB断面用）
    SECDIM_BRB_V1 = 1     % V1値
    SECDIM_BRB_V2 = 2     % V2値
    
    %% 断面リストデータの列インデックス（BRB断面用）
    % getSectionDimensionで取得される断面リストのBRBデータ構造
    SECLIST_BRB_PRODUCT = 1    % UB製品種別ID
    SECLIST_BRB_NY = 2         % 降伏軸力 [tonf]
    SECLIST_BRB_SUBTYPE = 3    % サブ番号（1,2,3等）
    SECLIST_BRB_WEIGHT = 4     % 単位重量 [N/mm]
    
    %% 応力度・検定比配列の列インデックス
    % stn・ration の1-12列は成分別（i端 n / j端 n+6）。ration の
    % 13,14列は梁中央の曲げ・軸力比、15,16列はS柱組合せ応力度比。
    STN_TAUV_I = 13       % stn: 梁i端の鉛直方向せん断応力度
    STN_TAUV_J = 14       % stn: 梁j端の鉛直方向せん断応力度
    STN_NCOL = 14         % stn の列数
    RATION_TAUV_I = 17    % ration: 梁i端の鉛直方向せん断検定比
    RATION_TAUV_J = 18    % ration: 梁j端の鉛直方向せん断検定比
    RATION_NCOL = 18      % ration の列数

    %% 変数タイプセット（境界値計算用）
    VTYPE_SET_BOUNDS = [PRM.WFS_H PRM.WFS_B ...
      PRM.WFS_TW PRM.WFS_TF PRM.HSS_D PRM.HSS_T ...
      PRM.HSR_D PRM.HSR_T PRM.BRB_V1 PRM.BRB_V2];

    %% enumerateNeighborとgetNeighborで近傍を列挙できる変数タイプ
    VTYPE_SET_NEIGHBOR = [PRM.WFS_H PRM.WFS_B ...
      PRM.WFS_TW PRM.WFS_TF PRM.HSS_D PRM.HSS_T ...
      PRM.BRB_V1 PRM.BRB_V2];

    %% UB種別
    UB400 = 101400
    UB490 = 101490
    UB385 = 101385
    UB440 = 101440
    
    %% ブレース種別
    BRACE_TENSION = 1001              % 引張のみ
    BRACE_TENSION_COMPRESSION = 1002  % 引張圧縮

    %% 物理定数
    GRAVITY = 9.80665     % 標準重力加速度 [m/s2]
    RHOS = 7.85           % 鋼材密度 [t/m3]
    GS   = 79400          % 炭素鋼のせん断弾性係数 [N/mm2]
    ES   = 205000         % 鋼材ヤング係数 [N/mm2]
    RHORC = 2.5           % RC密度 [t/m3]（24.5 kN/m3）

    %% 剛性低減係数
    % 剛性組立で「剛性 0」相当を表現する微小値（完全 0 は数値問題）
    STIFF_IGNORE_FACTOR = 1e-6
    % 無荷重の孤立自由度の対角剛性 [N/mm, N.mm/rad]
    STIFF_DOF_REGULARIZATION = 1e10

    %% 支点浮き上がり（SS7計算編 5.6）
    % 浮き上がり判定の数値許容差 [N]（支点鉛直ばね力、上向き正）
    UPLIFT_FORCE_TOL = 0

    %% 荷重ケース
    LT = 1                % G+P (長期荷重)
    EXP = 2               % L+Ex (X方向正)
    EXN = 3               % L-Ex (X方向負)
    EYP = 4               % L+Ey (Y方向正)
    EYN = 5               % L-Ey (Y方向負)

    %% スラブ合成効果
    COMPOSITE_SLAB_NONE = 0    % 合成効果なし
    COMPOSITE_SLAB_WIDTH = 1   % 幅指定
    COMPOSITE_SLAB_DIRECT = 2  % 直接指定
    % SS7入力マニュアル7.11のデッキ高さの上限 [mm]
    MAX_DECK_HEIGHT = 9999

    %% RC柱・梁Aの計算方法（せん断変形用・3択）
    RC_AREA_FLOOR_WALL_Q = 1    % 床と腰壁・垂壁を考慮
    RC_AREA_WALL_ONLY_Q = 2     % 腰壁・垂壁を考慮（SS7初期値）
    RC_AREA_SECTION_ONLY_Q = 3  % 部材断面のみ

    %% RC柱・梁Aの計算方法（軸変形用・2択、計算編3.2.2）
    RC_AREA_FLOOR_WALL_N = 1    % 床と腰壁・垂壁を考慮
    RC_AREA_SECTION_ONLY_N = 2  % 部材断面のみ

    %% ブレース取付位置
    BRACE_FOUNDATION_GIRDER_TOP = 1     % 梁上端
    BRACE_FOUNDATION_GIRDER_CENTER = 2  % 梁中心

    %% 基礎部のブレース取り付き位置（建物形状）
    BRACE_FOUNDATION_COLUMN_TOP = 1  % 基礎柱の天端位置
    BRACE_FOUNDATION_BEAM_TOP = 2    % 基礎梁の天端位置

    %% S梁の軸力を考慮した検定（SS7マニュアル 2.5.4 準拠）
    S_GIRDER_AXIAL_NONE = 1   % しない
    S_GIRDER_AXIAL_ALL  = 2   % する（すべて）
    S_GIRDER_AXIAL_AUTO = 3   % する（軸力が生じた梁のみ）(初期値)

    %% 梁水平面内変形の考慮（SS7マニュアル 2.3 応力計算条件 準拠）
    GIRDER_HSTIFF_ZERO = 1    % 剛性を0とする（微小化）(初期値)
    GIRDER_HSTIFF_ACTUAL = 2  % 原断面の剛性を考慮（Iz=Izo, Asy=Asyo）
    GIRDER_HSTIFF_RIGID = 3   % 変形しない（Iz=Iy×1000, Asy=∞）

    %% ペナルティ指標
    PENALTY_SUM_TOTAL = 0     % 総和
    PENALTY_MAXIMUM = 1       % 最大値
    PENALTY_WEIGHTED_NORM = 2 % 項別係数のノルム

    %% 結合状態
    PIN = 0               % ピン（回転剛性は0）
    FIX = Inf             % 剛接（回転剛性は無限大）

    %% 結合状態の入力値（柱・梁の結合状態（指定））
    JOINT_AUTO = -2       % 自動計算
    JOINT_FIX = -1        % 固定

    %% 保有耐力横補剛
    STIFFNING_EVENLY_DISTRIBUTTION = 1  % 等間隔配置
    STIFFNING_END_DISTRIBUTTION = 2     % 端部配置

    %% 保有耐力接合（仕口）
    JBS_STANDARD = 1  % 基準解説書式
    JBS_AIJ      = 2  % 鋼構造接合部設計指針式

    %% 設計ルート
    ROUTE_1   = 1     % ルート1
    ROUTE_2_1 = 21    % ルート2-1
    ROUTE_2_2 = 22    % ルート2-2
    ROUTE_3   = 3     % ルート3（保有水平耐力計算）

    %% 節点種類
    NODE_STANDARD = 0         % 標準節点
    NODE_FLEX_DIAPHRAGM = 10  % 柔床節点
    NODE_BRACE_FOR_GIRDER = 98  % ブレース用梁分割節点
    NODE_BRACE_FOR_COLUMN = 99  % ブレース用柱分割節点
    NODE_ABSORBED = 100       % 節点同一化で他節点へ吸収済み（無効節点）
    
    %% 梁種類
    GIRDER_STANDARD = 0       % 標準梁
    GIRDER_FOR_KBRACE1 = 96   % K形ブレース梁1（左側）
    GIRDER_FOR_KBRACE2 = 97   % K形ブレース梁2（右側）

    %% 柱種類
    COLUMN_STANDARD = 0       % 標準柱
    COLUMN_FOR_BRACE_FOUNDATION = 98  % ブレース柱（下側）
    COLUMN_FOR_BRACE_BODY = 99        % ブレース柱（上側）


    %% 新形式要素荷重・節点荷重の重量区分（第3版、行頭3列）
    WCLASS_LL = 1         % L.L（積載）
    WCLASS_DL = 2         % D.L（固定）
    WCLASS_DIRECT = 3     % 直接値（DL/LL空欄）
    WUSAGE_COMMON = 1     % 共通（用途空欄。長期・地震用の両方）
    WUSAGE_FRAME = 2      % ラーメン用
    WUSAGE_SEISMIC = 3    % 地震用
    WTYPE_FLOOR = 1       % 床自重
    WTYPE_GIRDER = 2      % 梁自重
    WTYPE_WALL = 3        % 壁自重
    WTYPE_SPECIAL = 4     % 特殊荷重
    WTYPE_CORRECTION = 5  % 補正
    WTYPE_FRAME_OUT = 6   % ﾌﾚｰﾑ外
    WTYPE_FOUNDATION = 7  % 基礎重量
    WTYPE_NAMES = {'床自重', '梁自重', '壁自重', '特殊荷重', ...
      '補正', 'ﾌﾚｰﾑ外', '基礎重量'}

    %% 部材種別（柱・梁共通）
    MEMBER_RANK_FA = 1
    MEMBER_RANK_FB = 2
    MEMBER_RANK_FC = 3
    MEMBER_RANK_FD = 4
    % RC基礎梁の配筋が不明な場合の引張鉄筋重心までの距離とj/d
    RC_GIRDER_DT = 80  % 引張縁からの距離 [mm]
    RC_GIRDER_J_RATIO = 7 / 8
    RC_GIRDER_DRIFT_LIMIT = 1 / 10  % 面積等価の終点の最大層間変形角
    % RC梁の曲げ破壊時のせん断応力度比の上限（計算編 表12.8）
    RC_GIRDER_RANK_FA_MAX_RATIO = 0.15
    RC_GIRDER_RANK_FB_MAX_RATIO = 0.20

    % 部材種別名称
    RANK_NONE = 0             % ランク対象外（RC等）
    MEMBER_RANK_NAME = {'FA', 'FB', 'FC', 'FD'}

    %% 柱・梁群の種別（SS7マニュアル計算編 表12.12）
    GROUP_RANK_A = 1
    GROUP_RANK_B = 2
    GROUP_RANK_C = 3
    GROUP_RANK_D = 4
    GROUP_RANK_A_MIN_RATIO = 0.5
    GROUP_RANK_A_MAX_C_RATIO = 0.2
    GROUP_RANK_C_MIN_RATIO = 0.5
    % 要求Bの通常制約はC境界から0.001の余裕を取る
    GROUP_RANK_B_MAX_C_RATIO = 0.499
    % 柱・梁群の種別の表示名（表12.12のA～D）
    GROUP_RANK_NAME = {'A', 'B', 'C', 'D'}
    % 群種別復元の二段階求解で共有する時間上限 (s)
    GROUP_RANK_RESTORE_MAX_TIME = 3

    %% 梁せい差の復元
    % 呼称の梁せい差の復元で、整数計画の各段が共有する時間上限 (s)
    GIRDER_HEIGHT_GAP_RESTORE_MAX_TIME = 3
    % 梁せい差の復元で1回に動かせる梁せいの上限 (mm)
    GIRDER_HEIGHT_GAP_RESTORE_MAX_STEP = 200

    %% ブレース配置タイプ
    BRACE_MEMBER_TYPE_X = 1          % X型配置
    BRACE_MEMBER_TYPE_K_UPPER = 2    % K上形
    BRACE_MEMBER_TYPE_K_LOWER = 3    % K下形
    BRACE_MEMBER_TYPE_ARBITRARY = 4  % 任意配置

    %% ブレースペア
    BRACE_MEMBER_PAIR_L = 1        % 左下がりブレース
    BRACE_MEMBER_PAIR_R = 2        % 右下がりブレース
    BRACE_MEMBER_PAIR_BOTH = 3     % 両方（入力専用、内部処理で展開される）
    BRACE_MEMBER_PAIR_BOTH_L = 4   % 両方の左下がりブレース
    BRACE_MEMBER_PAIR_BOTH_R = 5   % 両方の右下がりブレース

    %% ブレース通し
    BRACE_THROUGH_NONE = 0       % 通しなし
    BRACE_THROUGH_AUTO = 1       % 通し自動

    %% 剛部材倍率
    RIGID_SCALE = 1000        % 剛性倍率

    %% 局所探索
    MAX_NUM_PHASE = 100       % 最大フェーズ数
    MAX_FUSION_STALL = 3      % PFの連続非改善による打切り
    MAX_NUM_FUSION_OPERATION = 64  % 単独の実PFで選ぶ追加操作数の上限
    MAX_NUM_FUSION_CANDIDATE = 3   % 経路探索後に実評価する候補数の上限
    TOL_MAX_VIOLATION = 1e-4

    %% LSFR採択戦略種別
    LSFR_CURRENT = 0          % 現在点
    LSFR_PRIMITIVE = 1        % primitive候補
    LSFR_FUSION = 2           % fusion候補
    LSFR_RESTORATION = 3      % restoration候補
    
    %% UIモード
    UIMODE_CUI = 1;           % コマンドラインモード
    UIMODE_GUI = 2;           % GUIモード（設定ダイアログ）

    %% 探索条件の項目名とGAの履歴
    % GA専用の項目は再開時に省略でき、履歴の値を引き継ぐ。
    GA_OPTION_NAMES = {'population_size_in_GA', ...
      'max_stall_generations_in_GA', 'function_tolerance_in_GA'};
    % CSVで指定できる上限。時間上限は再開のたびに指定し直す。
    OPT_LIMIT_NAMES = [{'maxiter', 'maxtime'}, PRM.GA_OPTION_NAMES];
    % 最大フェーズ数は実行時引数と画面でのみ指定する。
    ALL_OPT_LIMIT_NAMES = [{'maxphase'}, PRM.OPT_LIMIT_NAMES];
    GA_HISTORY_INTERVAL = 10;  % 評価履歴を分ける世代数
    MAX_NUM_GA_INTERIM_CANDIDATE = 10;  % 1試行の途中解CSVの件数上限

    %% exitflag定義
    % 収束（正の値）
    EXITFLAG_CONVERGED = 1;           % 最適解に収束
    EXITFLAG_NO_IMPROVEMENT = 2;      % 改善が見られない（局所最適）
    EXITFLAG_TARGET_REACHED = 3;      % 目標値に到達

    % 停止条件（0）
    EXITFLAG_MAXITER = 0;             % 最大反復回数に到達

    % 最適化結果（負の値）
    EXITFLAG_NO_FEASIBLE = -1;         % 許容解なし
    EXITFLAG_TIMEOUT = -2;             % 時間制限到達
    EXITFLAG_USER_STOP = -3;           % ユーザー中断

    % ファイルエラー
    EXITFLAG_FILE_ERROR = -10;        % ファイルI/Oエラー

    % データエラー
    EXITFLAG_INPUT_ERROR = -100;       % 入力データエラー
    EXITFLAG_LIST_ERROR = -110;        % リストデータ内容エラー

    % 環境エラー
    EXITFLAG_ENV_ERROR = -200;         % 実行環境エラー

    % システムエラー
    EXITFLAG_LICENSE_ERROR = -500;     % ライセンス認証エラー
    EXITFLAG_INTERNAL_ERROR = -999;    % 予期しないエラー

    %% CSV 行末マーカー
    % ROW_END_MARKER: CSV 行末に出力する SS7 規約の論理行終端文字列
    % CONT_MARKER: body 最終列に置くと継続行扱いとなり ROW_END_MARKER を
    %   付与しない。marker 空は既定終端として ROW_END_MARKER を付与。
    ROW_END_MARKER = '<RE>';
    CONT_MARKER    = '<CONT>';

    %% 並列計算
    % PARALLEL_PROFILE: 並列プールを起動するクラスタプロファイル名
    PARALLEL_PROFILE = 'Processes';

    %% 節点重量表の表示下限
    % 絶対値がこの値未満の欄は空欄にする。床自重欄の有無による
    % 1行/2行モードの切替も同じ下限で判定する（kN）。
    NODAL_WEIGHT_BLANK_KN = 0.05;
  end
  methods(Static)
    %% nvar_of_section_type
    function n = nvar_of_section_type(section_type)
    %nvar_of_section_type - 断面種別ごとの変数種別数を取得
    %
    %   n = PRM.nvar_of_section_type(section_type) は、断面種別が持つ
    %   変数の個数を返す。
    %
    %   入力引数:
    %     section_type - 断面種別 (PRM.WFS, PRM.HSS, PRM.BRB 等)
    %
    %   出力引数:
    %     n - 変数種別数（H形鋼: 4, 角形鋼管/円形鋼管/BRB: 2, TB: 0）
    %
    %   例:
    %     n = PRM.nvar_of_section_type(PRM.WFS)  % returns 4
      % 梁用・柱用・ブレース用の区別は変数の個数に関係しないため、
      % 利用する断面リストの鉄骨形状の種別で判定する
      switch PRM.list_type_of_section_type(section_type)
        case PRM.WFS
          n = 4;
        case {PRM.HSS, PRM.HSR, PRM.BRB}
          n = 2;
        case PRM.TB
          n = 0;
        otherwise
          error('未対応の断面種別です: %d', section_type)
      end
      return
    end

    %% list_type_of_section_type
    function list_type = list_type_of_section_type(section_type)
    %list_type_of_section_type - 断面種別が利用するリストの鉄骨形状種別
    %
    %   list_type = PRM.list_type_of_section_type(section_type) は、
    %   梁用・柱用・ブレース用に分かれた断面種別を、その断面が候補を取る
    %   断面リストの鉄骨形状の種別（PRM.WFS, PRM.HSS, PRM.HSR 等）に
    %   対応させる。柱用H形鋼（CWFS, CWFSI）とブレースH形鋼（BWFS）は
    %   H形鋼リスト、ブレース角形鋼管（BHSS）は角形鋼管リスト、ブレース
    %   円形鋼管（BHSR）は円形鋼管リストを使う。他の種別はそのまま返す。
    %
    %   入力引数:
    %     section_type - 断面種別の配列 (PRM.CWFS, PRM.BHSS 等)
    %
    %   出力引数:
    %     list_type - 断面リストの鉄骨形状の種別の配列（入力と同形）
    %
    %   例:
    %     PRM.list_type_of_section_type([PRM.CWFSI; PRM.HSS])
    %     % returns [10; 20]
      list_type = section_type;
      is_wfs_list = ismember(section_type, [PRM.WFS, PRM.BWFS, ...
        PRM.CWFS, PRM.CWFSI]);
      list_type(is_wfs_list) = PRM.WFS;
      list_type(section_type == PRM.BHSS) = PRM.HSS;
      list_type(section_type == PRM.BHSR) = PRM.HSR;
      return
    end
    
    %% load_case_name
    function lcname = load_case_name(idlc)
    %load_case_name - 荷重ケース短縮名を取得
    %
    %   lcname = PRM.load_case_name(idlc) は、組合せ前テーブル
    %   （設計応力表）用の短縮名を返す。
    %
    %   入力引数:
    %     idlc - 荷重ケースID (PRM.LT, PRM.EXP, PRM.EXN 等)
    %
    %   出力引数:
    %     lcname - 荷重ケース短縮名 ('G+P', 'EX+', 'EX-' 等)
    %
    %   例:
    %     PRM.load_case_name(PRM.EXP)  % 'EX+'
      switch idlc
        case PRM.LT,  lcname = 'G+P';
        case PRM.EXP, lcname = 'EX+';
        case PRM.EXN, lcname = 'EX-';
        case PRM.EYP, lcname = 'EY+';
        case PRM.EYN, lcname = 'EY-';
      end
      return
    end

    %% load_case_combo_name
    function lcname = load_case_combo_name(idlc)
    %load_case_combo_name - 荷重組合せケース名を取得
    %
    %   lcname = PRM.load_case_combo_name(idlc) は、断面算定表
    %   （S梁/S柱/ブレース）用の組合せ名を返す。
    %
    %   入力引数:
    %     idlc - 荷重ケースID (PRM.LT, PRM.EXP, PRM.EXN 等)
    %
    %   出力引数:
    %     lcname - 組合せ名 ('L', 'L+Ex', 'L-Ex' 等)
    %
    %   例:
    %     PRM.load_case_combo_name(PRM.EXP)  % 'L+Ex'
      switch idlc
        case PRM.LT,  lcname = 'L';
        case PRM.EXP, lcname = 'L+Ex';
        case PRM.EXN, lcname = 'L-Ex';
        case PRM.EYP, lcname = 'L+Ey';
        case PRM.EYN, lcname = 'L-Ey';
      end
      return
    end

    %% get_id_section_type
    function section_type = get_id_section_type(char_section_type)
    %get_id_section_type - 断面種別文字列から断面種別IDを取得
    %
    %   section_type = PRM.get_id_section_type(char_section_type) は、
    %   文字列形式の断面種別を数値IDに変換する。
    %
    %   入力引数:
    %     char_section_type - 断面種別文字列のセル配列
    %                         {'H', 'Ｈ', '□', 'アンボンドブレース(耐震)'}
    %
    %   出力引数:
    %     section_type - 断面種別ID配列
    %                    PRM.WFS, PRM.HSS, PRM.BRB, PRM.OTS 等
    %
    %   例:
    %     ids = PRM.get_id_section_type({'H', '□'})
    %     % returns [10; 20]
      n = length(char_section_type);
      section_type = nan(n,1);
      for i=1:n
        cst = char_section_type{i};
        if ismissing(cst)
          cst = '';
        end
        switch cst
          case 'H'
            section_type(i) = PRM.WFS;
          case 'Ｈ'
            section_type(i) = PRM.WFS;
          case '□'
            section_type(i) = PRM.HSS;
          case '○'
            section_type(i) = PRM.HSR;
          case '〇'
            section_type(i) = PRM.HSR;
          case 'アンボンドブレース(耐震)'
            section_type(i) = PRM.BRB;
          case '引張ブレース'
            section_type(i) = PRM.TB;
          case ''
            section_type(i) = PRM.OTS;
        end
      end
      return
    end
    
    %% get_id_column_section_type
    function section_type = get_id_column_section_type(char_shape)
    %get_id_column_section_type - 柱断面の鉄骨形状から断面種別IDを取得
    %
    %   section_type = PRM.get_id_column_section_type(char_shape) は、
    %   S柱断面ブロック第10列の鉄骨形状（省略時は断面リストの鉄骨形状）
    %   を柱の断面種別IDに変換する。表記は断面リストと同じ
    %   get_id_section_type で判定し、HはX方向強軸の柱用H形鋼、I・Ｉは
    %   Y方向強軸の柱用H形鋼に読み替える。柱に使えない形状（ブレース用、
    %   空欄、未知の表記）はNaNにする。
    %
    %   入力引数:
    %     char_shape - 鉄骨形状文字列のセル配列 {'H', 'Ｉ', '□', ...}
    %
    %   出力引数:
    %     section_type - 断面種別ID配列
    %                    PRM.CWFS, PRM.CWFSI, PRM.HSS, PRM.HSR, NaN
    %
    %   例:
    %     PRM.get_id_column_section_type({'H'; 'I'})  % returns [12; 13]
      section_type = PRM.get_id_section_type(char_shape);
      section_type(section_type == PRM.WFS) = PRM.CWFS;
      is_i = strcmp(char_shape, 'I') | strcmp(char_shape, 'Ｉ');
      section_type(is_i(:)) = PRM.CWFSI;
      is_column = ismember(section_type, [PRM.CWFS, PRM.CWFSI, ...
        PRM.HSS, PRM.HSR]);
      section_type(~is_column) = NaN;
      return
    end

    %% get_id_ubb_type
    function ubb_type = get_id_ubb_type(char_ubb_type)
    %get_id_ubb_type - UBB種別文字列からUBB種別IDを取得
    %
    %   ubb_type = PRM.get_id_ubb_type(char_ubb_type) は、アンボンド
    %   ブレースの種別文字列を数値IDに変換する。
    %
    %   入力引数:
    %     char_ubb_type - 耐震タイプの製品種別名のセル配列
    %
    %   出力引数:
    %     ubb_type - UB製品種別ID配列。空欄はPRM.OTS、未定義はNaN。
    %
    %   例:
    %     ids = PRM.get_id_ubb_type({'UB400', 'UB490'})
    %     % returns [101400; 101490]
      n = length(char_ubb_type);
      ubb_type = nan(n,1);
      for i=1:n
        cut = char_ubb_type{i};
        if ismissing(cut)
          cut = '';
        end
        switch cut
          case 'UB400'
            ubb_type(i) = PRM.UB400;
          case 'UB490'
            ubb_type(i) = PRM.UB490;
          case 'UB385'
            ubb_type(i) = PRM.UB385;
          case 'UB440'
            ubb_type(i) = PRM.UB440;
          case ''
            ubb_type(i) = PRM.OTS;
        end
      end
      return
    end

    %% route_to_n_beam
    function n = route_to_n_beam(route)
    %route_to_n_beam - 設計ルートから梁設計用せん断力の割増率nを取得
    %
    %   n = PRM.route_to_n_beam(route) は、S梁の設計用せん断力
    %   Q_D = Q_L + n*Q_E に用いる割増率nをルート別に返す
    %   （SS7入力編 割増率n）。
    %
    %   入力引数:
    %     route - 設計ルート（PRM.ROUTE_1 等）
    %
    %   出力引数:
    %     n - 割増率（ROUTE_1/ROUTE_3=1.50, ROUTE_2_1=2.00,
    %                 ROUTE_2_2=1.50, その他=1.00）
      switch route
        case PRM.ROUTE_1,   n = 1.50;
        case PRM.ROUTE_2_1, n = 2.00;
        case PRM.ROUTE_2_2, n = 1.50;
        case PRM.ROUTE_3,   n = 1.50;
        otherwise,          n = 1.00;
      end
      return
    end

    %% get_tb_shape_code
    function shape_code = get_tb_shape_code(type_str)
    %get_tb_shape_code - TB種別文字列から形状コードを取得
    %
    %   shape_code = PRM.get_tb_shape_code(type_str) は、type 文字列の
    %   ハイフン前プレフィックスで形状を判定する。
    %
    %   入力引数:
    %     type_str - TB種別文字列（例: 'L-75x75x6'）
    %
    %   出力引数:
    %     shape_code - 形状コード（PRM.TB_L 等）
      tokens = split(type_str, '-');
      prefix = tokens{1};
      switch prefix
        case 'L'
          shape_code = PRM.TB_L;
        case '2L'
          shape_code = PRM.TB_2L;
        case '2L(並)'
          shape_code = PRM.TB_2LP;
        case '['
          shape_code = PRM.TB_C;
        case '2['
          shape_code = PRM.TB_2C;
        case 'TB'
          shape_code = PRM.TB_TB;
        case 'FB'
          shape_code = PRM.TB_FB;
        otherwise
          error('PRM:UnknownTbShape', '未知のTB形状: %s', type_str);
      end

      return
    end
  end
end
