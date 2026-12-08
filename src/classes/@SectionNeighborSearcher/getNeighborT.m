function [vup, vdw, upsec, dwsec, idvartarget] = getNeighborT( ...
  obj, xvar, idvar, options)
%getNeighborT - 板厚の上下候補値と対応断面を取得する
%
%   [vup, vdw, upsec, dwsec, idvartarget] = ...
%     getNeighborT(obj, xvar, idvar, options) は、対象変数を使う
%   代表断面ごとに、その代表断面が選べる候補断面のうち同じ寸法範囲の
%   ものから板厚の上下候補を選ぶ。候補行への展開は行わない。
%
%   入力引数:
%     obj - 近傍探索オブジェクト
%     xvar - 現在の設計変数 [1×nx]
%     idvar - 対象変数番号
%     options - 寸法差の許容値を含むオプション
%
%   出力引数:
%     vup, vdw - 上下の板厚候補 [n×1]
%     upsec, dwsec - 上下の候補値を選んだ断面寸法
%     idvartarget - 対応する断面の設計変数番号

vup = zeros(0, 1);
vdw = zeros(0, 1);
upsec = [];
dwsec = [];
idvartarget = [];
xvar = xvar(:)';
% HSS断面の変数IDを取得
idsec2var = obj.idMapper_.idsec2var;
idsec2shape = obj.idMapper_.idsec2shape;
idhss2x = idsec2var(idsec2shape == PRM.HSS, 1:2);

if isempty(idvar)
  return
end

if all(idhss2x(:,PRM.SECDIM_HSS_T) ~= idvar)
  return
end

% 計算準備
idhss2rephss = obj.idMapper_.idhss2rephss;
idrephss2hss = obj.idMapper_.idrephss2hss;
idhss2sec = obj.idMapper_.idhss2sec;

% 設計変数を共有する角形鋼管の代表断面を取り出す。
idhss = unique(idrephss2hss(idhss2rephss(idhss2x(:,PRM.SECDIM_HSS_T) ...
  == idvar)));
sechss = xvar(idhss2x(idhss, :));
nsec = size(sechss, 1);
idvartarget = idsec2var(idhss, :);

% 代表断面ごとに、選べる候補断面からサイズアップ・ダウン断面を検索
upsec = zeros(nsec, 2);
dwsec = zeros(nsec, 2);
for id = 1:nsec
  idsec = obj.idMapper_.getSectionsWithSameRepresentative( ...
    idhss2sec(idhss(id)));
  secdimlist = obj.standardAccessor_.getValidSectionDimension(idsec);
  [upsec_, dwsec_] = SectionNeighborSearcher.findUpDownHssThick(...
    sechss(id, :), secdimlist, options);
  if isempty(upsec_)
    upsec_ = sechss(id, 1:2);
  end
  upsec(id, :) = upsec_(1:2);
  if isempty(dwsec_)
    dwsec_ = sechss(id, 1:2);
  end
  dwsec(id, :) = dwsec_(1:2);
end

% 共有する変数では上側の最大値、下側の最小値を採る。
[vup, id] = max(upsec(:, PRM.SECDIM_HSS_T));
upsec = upsec(id, :);
[vdw, id] = min(dwsec(:, PRM.SECDIM_HSS_T));
dwsec = dwsec(id, :);
if vup == xvar(idvar)
  vup = zeros(0, 1);
end
if vdw == xvar(idvar)
  vdw = zeros(0, 1);
end

return
end
