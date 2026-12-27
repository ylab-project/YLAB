function [lbc_nominal, lbc_nominal_bk] = calc_nominal_lb_column( ...
  lmc, lmc_bk, nominal_column, braced)
%calc_nominal_lb_column - 名目柱部材の横補剛間隔を計算する
%
%   [lbc_nominal, lbc_nominal_bk] = calc_nominal_lb_column(
%     lmc, lmc_bk, nominal_column, braced) は、柱ごとに端部控除前と
%   控除後の横補剛間隔を求める。未分割の柱は部材長をそのまま使い、
%   分割した柱は指定方向の補剛点で区切って区間長を合計する。
%
%   入力引数:
%     lmc            - 端部控除前の部材長（構造心間距離）[nmc×1] (mm)
%                      Lb1、Lb2とH形鋼柱の横座屈長さに使う
%     lmc_bk         - 端部控除後の部材長 [nmc×1] (mm)
%                      柱の座屈長さの計算に使う
%     nominal_column - 柱脚から柱頭の順に部材番号を格納した構造体
%     braced         - 各内部節点が補剛点か [nnmc×nbound logical]
%                      nboundは最大分割数から1を引いた値（最小1）
%
%   出力引数:
%     lbc_nominal    - 控除前の横補剛間隔 [nnmc×4] (mm)
%     lbc_nominal_bk - 控除後の横補剛間隔 [nnmc×4] (mm)
%       列順: is, ie, max, count
%         is:    開始端横補剛間隔（最下端区間 = Lb1）
%         ie:    終了端横補剛間隔（最上端区間 = Lb2）
%         max:   最大横補剛間隔
%         count: 横補剛区間数（補剛数 = count - 1）

idnmc2mc = nominal_column.idmec;
nnmc = size(idnmc2mc, 1);
nseg = nominal_column.idsub(:, 2);

% 全柱を未分割として求め、分割した柱だけ後で書き換える。未分割の柱は
% 柱脚側、柱頭側、最大の横補剛間隔が部材長に等しく、区間数は1になる。
imcs = idnmc2mc(:, 1);
lmc = lmc(:);
lmc_bk = lmc_bk(:);
lbc_nominal = [repmat(lmc(imcs), 1, 3) ones(nnmc, 1)];
lbc_nominal_bk = [repmat(lmc_bk(imcs), 1, 3) ones(nnmc, 1)];

% 分割した柱では控除前後で同じ補剛点を使う。
for inmc = find(nseg > 1)'
  imcs = idnmc2mc(inmc, 1:nseg(inmc));
  is_braced = braced(inmc, 1:nseg(inmc)-1);
  lbc_nominal(inmc, :) = summarize_bracing(lmc(imcs), is_braced);
  lbc_nominal_bk(inmc, :) = summarize_bracing(lmc_bk(imcs), is_braced);
end

return
end

%--------------------------------------------------------------
function lbc = summarize_bracing(seg_length, is_braced)
%summarize_bracing - 分割した柱の横補剛間隔と区間数を求める
%
%   lbc = summarize_bracing(seg_length, is_braced) は、補剛点でない
%   内部境界で隣接セグメント長を1パスで合算し、開始端、終了端、
%   最大および区間数を1行へ集約する。
%
%   入力引数:
%     seg_length - 名目柱内の各部材の長さ [nseg×1] (mm)
%     is_braced  - 内部境界が補剛点か [1×(nseg-1) logical]
%
%   出力引数:
%     lbc - 横補剛間隔 [1×4]（is, ie, max, count）

% 補剛点の境界だけ区間番号を進め、同一区間のセグメントを合算する
group = cumsum([1; is_braced(:)]);
spans = accumarray(group, seg_length(:));
lbc = [spans(1) spans(end) max(spans) length(spans)];

return
end
