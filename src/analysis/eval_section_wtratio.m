function [conwt, drank] = eval_section_wtratio(secdim, com, ...
  options, Fs, isSNsec, grank, crank, is_wtcon, idsrep)
%eval_section_wtratio - 候補断面の幅厚比制約と種別を評価する
%
%   [conwt, drank] = eval_section_wtratio(secdim, com, ...
%     options, Fs, isSNsec, grank, crank, is_wtcon, idsrep) は、
%   写像済み候補の材料と実効要求から代表断面ごとの評価値を返す。
%
%   入力引数:
%     secdim   - 写像済み断面寸法 [nsec×7] (mm)
%     com      - 部材・断面・材料と要求種別
%     options  - 共通オプション
%     Fs       - 計算済みの断面材料F値 [nsec×1] (N/mm²)
%     isSNsec  - SN材の断面 [nsec×1]
%     grank    - 梁の実効要求種別 [nsec×1]
%     crank    - 柱の実効要求種別 [nsec×1]
%     is_wtcon - 幅厚比制約の対象断面 [nsec×1]
%     idsrep   - 評価する代表断面番号 [n×1]（省略時は全代表断面）
%
%   出力引数:
%     conwt - 対象代表断面順の幅厚比制約 [n×1]（無効・未対応は0）
%     drank - 対象代表断面順の補正前種別 [n×1]（未対応は0）

if nargin < 9
  idsrep = (1:height(com.section.representative))';
end
idsrep2s = com.section.representative.idsec(idsrep);
stype = com.section.representative.section_type(idsrep);
[conwt, drank] = calc_wtratio(secdim, Fs, idsrep2s, ...
  stype, grank, crank, isSNsec, options);
is_target = is_wtcon(idsrep2s) & drank > PRM.RANK_NONE;
conwt(is_target) = conwt(is_target) + ...
  options.coptions.alfa_section_wt_ratio;
conwt(~is_target) = 0;

return
end
