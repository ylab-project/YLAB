function [exitflag, result, com] = YLAB(varargin) %#ok<STOUT>
%YLAB - 鋼構造骨組の最適設計プログラム
%
%   局所探索または遺伝的アルゴリズムで建物の断面設計を行う。
%
%   構文:
%     [exitflag, result, com] = YLAB('param1', value1, ...)
%
%   入力引数:
%     varargin - 名前と値の組、および以下のオプションフラグ
%     inputfile    - 入力データのCSVファイルパス（必須）
%     outputfile   - 結果を出力するCSVファイルパス（必須）
%     exemode      - 実行モード（デフォルト: 'OPT'）
%         'OPT'      - 最適化実行
%         'CHECK'    - 断面検定のみ（最適化なし）
%         'CONVERT'  - SS7形式への荷重データ変換
%     uimode       - UIモード（デフォルト: 'CUI'）
%         'GUI'      - 設定ダイアログを表示
%         'CUI'      - コマンドライン引数で実行
%     solutionfile - 初期解の断面リスト（CSV/MAT）
%     optionfile   - オプションを記述したCSVファイル
%     matfile      - 計算履歴ファイル（中断再開用）
%                    GAは同じ入力と試行範囲で指定し、同じ履歴を更新。
%                    移動時は同名の.mat.partsフォルダも一緒に移す。
%                    版の違い、照合不一致、区間の欠落時は保存集団を
%                    再評価して残りの世代を探索。
%                    再開後のmaxtimeに履歴の照合時間を含めない。
%     lsfr_diagnostic_file - LSFR反復診断情報の保存先MATファイル
%     fusion_keep_ratio - 3操作後の経路継続率（既定0.70）
%     trial        - 試行番号（履歴管理用）
%     phase        - 開始フェーズ番号
%     iter         - 開始繰返し番号
%     maxphase     - 最大フェーズ数（計算時間制御）
%     maxiter      - 各フェーズの反復上限（GAは世代上限）
%                    0は初期解評価。省略時は局所探索200回、GA既定値
%     maxtime      - LSFR・GAの1試行（全フェーズ）の秒数
%                    省略時は無制限
%     population_size_in_GA - 集団サイズ（探索時は2以上）
%     max_stall_generations_in_GA - 停滞世代数
%     function_tolerance_in_GA - 収束許容差
%     iter_set はオプションCSV、入力CSV、試行1の順に優先する。
%     両CSVの maxiter_in_LS は警告して無視する。maxiter に移す。
%     例: 'maxiter', 2, 'maxtime', 600, '-alg:GA'
%     画面の変更、引数、オプションCSV、入力CSV、既定値の順に優先。
%     生成ファイルには画面で確定した方式・並列設定・上限を残す。
%     numworkers   - 並列プールのワーカー数。整数、またはPコアと
%                    Eコアを含む有効物理コア数に対する割合 'N%'
%                    省略時は '100%'
%
%   オプションフラグ:
%     -pdf         - PDFレポートを作成
%     -nopdf       - PDFレポートの作成をスキップ（デフォルト）
%     -nopreprocess - 断面リスト事前処理を無効化
%     -parallel    - 並列で評価する。逐次と併記した場合は後を優先
%     -sequential  - 逐次で評価する
%     -alg:LSR      - 全PhaseでLSRを使用
%     -alg:LSFR     - 全PhaseでLSFRを使用（デフォルト）
%     -alg:LSR_LSFR - Phase 1はLSR、以降はLSFR
%     -alg:GA       - GAを使用
%     -exportinterim - GAのmatfileから途中解のみを新しいCSVに出力
%                    例: '-alg:GA', 'matfile', file, '-exportinterim'
%     -dev         - 開発者モード（GUIで起動）
%     -version     - バージョン情報を表示して終了
%
%   出力引数:
%     exitflag     - 実行結果フラグ（0以上: 正常、負: エラー）
%     result       - 結果要約構造体
%     com          - 共通オブジェクト構造体
%
%   出力ファイル:
%     *_output.csv   - 最適化結果の断面リスト
%     *-*.pdf        - 詳細な計算書（-pdf指定時）
%     *.log          - 実行ログ
%
%   例:
%     % GUIモード（設定ダイアログを表示）
%     YLAB
%     YLAB('uimode', 'GUI')  % 上と同じ
%
%     % 結果確認のみ
%     YLAB('exemode', 'CHECK', ...
%       'inputfile', 'data/S4.csv', ...
%       'outputfile', 'out/S4_check.csv')
%
%     % 最適化を実行してPDFレポートを作成
%     YLAB('inputfile', 'data/T1R.csv', ...
%       'outputfile', 'out/T1R_opt.csv', '-pdf')
%
%     % 断面リスト事前処理を無効化して確認
%     YLAB('exemode', 'CHECK', ...
%       'inputfile', 'data/S4.csv', ...
%       'outputfile', 'out/S4_check.csv', '-nopreprocess')
%
%   バージョン確認:
%     YLAB('-version')
%
%   参照:
%     README.md, install.m, build.m
%
%   Copyright (c) Yamakawa Laboratory, Tokyo University of Science.

% このファイルはヘルプ表示専用です。
% 実際の処理はYLAB.p（Pコード）が実行されます。
error('YLAB:helpOnly', ...
  'This file is for help display only. Use YLAB.p for execution.');

end
