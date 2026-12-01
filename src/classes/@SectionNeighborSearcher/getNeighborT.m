function [vup, vdw, upsec, dwsec, idvartarget] = getNeighborT( ...
  obj, xvar, idvar, options)
%getNeighborT - 板厚の上下候補値と対応断面を取得する
%
%   [vup, vdw, upsec, dwsec, idvartarget] = ...
%     getNeighborT(obj, xvar, idvar, options) は、同じ寸法範囲の
%   規格断面から板厚の上下候補を選ぶ。候補行への展開は行わない。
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

idslist = obj.idMapper_.getIdSlistofVar(idvar);
if isempty(idslist)
  return
end

% 計算準備
idhss2rephss = obj.idMapper_.idhss2rephss;
idrephss2hss = obj.idMapper_.idrephss2hss;

% 断面寸法を取得（配列対応、uniqueなし）
nslist = length(idslist);
if nslist == 1
  % 単一リストはそのまま処理（最も効率的）
  secdimlist = obj.standardAccessor_.getSectionDimension(idslist);
else
  % 複数リストはcell配列で結合（uniqueなし）
  dims = cell(nslist, 1);
  for i = 1:nslist
    dims{i} = obj.standardAccessor_.getSectionDimension(idslist(i));
  end
  secdimlist = vertcat(dims{:});  % 全断面情報を保持
end

idhss = unique(idrephss2hss(idhss2rephss(idhss2x(:,PRM.SECDIM_HSS_T) ...
  == idvar)));
sechss = xvar(idhss2x(idhss, :));
nsec = size(sechss, 1);
idvartarget = idsec2var(idhss, :);

% サイズアップ・ダウン断面の検索
upsec = zeros(nsec, 2);
dwsec = zeros(nsec, 2);
for id = 1:nsec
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