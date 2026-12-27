function [conslr, slratio] = calc_girder_stiffening(...
  sdimg, Ag, Izg, Zyg, Zpyg, lmg, Fg, slr, options)
%calc_girder_stiffening - H形鋼梁の保有耐力横補剛を検定する
%
%   [conslr, slratio] = calc_girder_stiffening(sdimg, Ag, Izg, Zyg,
%     Zpyg, lmg, Fg, slr, options) は、均等間隔と端部の検定のうち
%   適用できる配置から制約値を求める（SS7計算編6.4.7）。
%
%   入力引数:
%     sdimg   - 梁断面寸法 [ng×5] (mm)
%     Ag      - 断面積 [ng×1] (mm2)
%     Izg     - 弱軸の断面二次モーメント [ng×1] (mm4)
%     Zyg     - 強軸の断面係数 [ng×1] (mm3)
%     Zpyg    - 強軸の塑性断面係数 [ng×1] (mm3)
%     lmg     - 名目梁の長さ [ng×1] (mm)
%     Fg      - 鋼材の基準強度 [ng×1] (N/mm2)
%     slr     - 左右端の検定対象と補剛間隔
%     options - 横補剛の余裕率を含む共通オプション
%
%   出力引数:
%     conslr  - 余裕率を含む制約値 [ng×1]（0以下で満足）
%     slratio - 余裕率を含まない検定比・検定結果とMyを超える範囲

% 計算の準備
ng = length(Ag);
iy = sqrt(Izg./Ag);
lam_y = lmg./iy;

%  --- 均等配置 ---
ppp = zeros(ng,1); ppp(Fg==235) = 170; ppp(Fg==325) = 130;
nreq = max(ceil((lam_y-ppp)/20),0);
lbreq1 = (ppp+20*nreq).*iy./(nreq+1);
% 両端が検定対象の梁だけ均等間隔の検定を行う。
istarget_equal = all(slr.istarget,2);
rrr1 = zeros(ng,1);
rrr1(istarget_equal) = lbreq1(istarget_equal)./slr.lbmax(istarget_equal);

% --- 端部配置 ---
cc1 = zeros(ng,1); cc1(Fg==235) = 250; cc1(Fg==325) = 200;
cc2 = zeros(ng,1); cc2(Fg==235) = 65; cc2(Fg==325) = 50;
Hg = sdimg(:,1);
Afg = sdimg(:,2).*sdimg(:,4);
lbreq2 = min([cc1.*Afg./Hg cc2.*iy],[],2);
% 補剛間隔は実長を保ち、端部の検定では対象端の最大値を使う。
lblr = max(slr.lb.*slr.istarget,[],2);
% 端部に設ける方法は、いずれかの端が検定対象の梁で検定する。
istarget_end = any(slr.istarget,2);
rrr2 = zeros(ng,1);
rrr2(istarget_end) = lbreq2(istarget_end)./lblr(istarget_end);
% 許容間隔/実間隔が大きい方の方法で検定する。実間隔/許容間隔が
% 1-余裕率以下なら、制約値は0以下になる。
rrr = max(rrr1,rrr2);
aslr = options.coptions.alfa_slenderness_ratio;
conslr = 1-(1-aslr)*rrr;
conslr(~istarget_end) = -1;

% 出力用
if nargout==2
  % 両端がMpなら中央で曲げが0になる。片端ピンならその端が0で
  % 反対端からMyまでの距離は両端がMpの場合の2倍になる。
  alfa = zeros(ng,1); alfa(Fg==235) = 1.2; alfa(Fg==325) = 1.1;
  lbmy = lmg.*(1-Zyg./(alfa.*Zpyg));
  lbmy(istarget_equal) = 0.5*lbmy(istarget_equal);
  slratio.lg = lmg;
  slratio.lbmax = slr.lbmax;
  slratio.lambda = lam_y;
  slratio.nreq = nreq;
  slratio.lbreq1 = lbreq1;
  slratio.lbreq2 = lbreq2;
  slratio.lbmy = lbmy.*slr.istarget;
  slratio.isOkEqual = rrr1 >= 1;
  slratio.isOkEnd = rrr2 >= 1;
  slratio.isOk = rrr >= 1 | ~istarget_end;
  % 検定比は実間隔/許容間隔。検定対象外の梁は0とする。
  slratio.ratio = zeros(ng,1);
  slratio.ratio(istarget_end) = 1./rrr(istarget_end);
end

return
end
