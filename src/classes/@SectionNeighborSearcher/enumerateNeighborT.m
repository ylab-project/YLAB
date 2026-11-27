function [xlist, xup, xdw, idvartarget, idvlist] = ...
  enumerateNeighborT(obj, xvar, idvar, options)
%enumerateNeighborT - 角形鋼管の板厚tの近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvartarget, idvlist] = ...
%     enumerateNeighborT(obj, xvar, idvar, options) は、板厚の上下候補を
%   返す。対象変数だけを変更する。
%
%   入力引数:
%     obj     - SectionNeighborSearcherインスタンス
%     xvar    - 現在の変数値 [1×nx]
%     idvar   - 対象変数ID（空なら候補なし）
%     options - 寸法差の許容値を含むオプション
%
%   出力引数:
%     xlist       - 上下の候補行 [n×nx]
%     xup         - 上側の候補行 [nup×nx]
%     xdw         - 下側の候補行 [ndw×nx]
%     idvartarget - 対応する断面の設計変数番号
%     idvlist     - 上下の候補行番号（up, dw）

% 対象かチェック
nx = length(xvar);
xlist = zeros(0, nx);
xup = zeros(0, nx);
xdw = zeros(0, nx);

% HSS断面の変数IDを取得
idsec2var = obj.idMapper_.idsec2var;
idsec2shape = obj.idMapper_.idsec2shape;
idhss2x = idsec2var(idsec2shape == PRM.HSS, 1:2);

if isempty(idvar)
  idvartarget = [];
  return
end

if all(idhss2x(:,PRM.SECDIM_HSS_T) ~= idvar)
  idvartarget = [];
  return
end

idslist = obj.idMapper_.getIdSlistofVar(idvar);
if isempty(idslist)
  idvartarget = [];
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

% 現在値
t0 = xvar(idvar);
idhss = unique(idrephss2hss(idhss2rephss(idhss2x(:,2) == idvar)));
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

% 近傍解集合
tup = max(upsec(:,2));
if (tup ~= t0)
  xup = xvar;
  xup(idvar) = tup;
end

tdw = min(dwsec(:,2));
if (tdw ~= t0)
  xdw = xvar;
  xdw(idvar) = tdw;
end

% 近傍解集合の整理
nup = size(xup, 1);
ndw = size(xdw, 1);
nnn = [ones(1, nup) -ones(1, ndw)];
[xlist, ia] = unique([xup; xdw], 'rows', 'stable');
nnn = nnn(ia);
idvlist.up = find(nnn > 0);
idvlist.dw = find(nnn < 0);

return
end