function fval = objective_lsr_xvar(xvar, com, options)
%objective_lsr_xvar - 設計変数のみから目的関数を評価する
%
%   fval = objective_lsr_xvar(xvar, com, options) は、設計変数から
%   断面寸法を選び、入力部材の積算用固定量から計算する
%   objective_lsr を実行して目的関数値を返す。断面を選んでいない
%   呼び出し元から使う。
%
%   入力引数:
%     xvar    - 設計変数ベクトル
%     com     - 断面管理と入力柱を含む共通データ
%     options - 計算オプション構造体
%
%   出力引数:
%     fval    - 総コスト [スカラ]
%
%   備考:
%     - xvar は正規化せず、渡された評価点のまま断面を選ぶ。
%     - 目的関数値のみを返す。詳細集計や積算が必要な呼び出し元は、
%       選んだ断面を渡して objective_lsr を直接呼ぶ。
%     - 関連関数: objective_lsr

secdim = com.secmgr.findNearestSection(xvar, options);
fval = objective_lsr(secdim, com.secmgr, com.steel_cost, com.section);

return
end
