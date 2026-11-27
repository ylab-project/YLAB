function [xlist, xup, xdw, idvartarget, idvlist] = ...
  enumerateNeighborTf(obj, xvar, idvar, options)
%enumerateNeighborTf - フランジ厚tfの近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvartarget, idvlist] = ...
%     enumerateNeighborTf(obj, xvar, idvar, options) は、板厚の上下候補を
%   返す。単独のH形鋼断面では選んだ断面の板厚対を使う。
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
xvar = xvar(:)';

% WFS断面の厚さインデックス配列（tw, tf連動更新用）
THICK_IDX = [PRM.SECDIM_WFS_TW PRM.SECDIM_WFS_TF];

% WFS断面の変数IDを取得
idsec2var = obj.idMapper_.idsec2var;
idsec2shape = obj.idMapper_.idsec2shape;
idwfs2x = idsec2var(idsec2shape == PRM.WFS, 1:4);

if isempty(idvar)
  idvartarget = [];
  return
end

if all(idwfs2x(:,PRM.SECDIM_WFS_TF) ~= idvar)
  idvartarget = [];
  return
end

idslist = obj.idMapper_.getIdSlistofVar(idvar);
if isempty(idslist)
  idvartarget = [];
  return
end

% 計算準備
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
tf0 = xvar(idvar);
% 事前計算されたマッピングを使用
idwfs = obj.idvar2wfsCell_{idvar};
secwfs = xvar(idwfs2x(idwfs, :));
nsec = size(secwfs, 1);
idvartarget = idsec2var(idwfs, :);

% サイズアップ・ダウン断面の検索
upsec = zeros(nsec, 4);
dwsec = zeros(nsec, 4);
for id = 1:nsec
  [upsec_, dwsec_] = SectionNeighborSearcher.findUpDownWfsThick(...
    secwfs(id, :), 'tf', secdimlist, options);
  if isempty(upsec_)
    upsec_ = secwfs(id, 1:4);
  end
  upsec(id, :) = upsec_(1:4);
  if isempty(dwsec_)
    dwsec_ = secwfs(id, 1:4);
  end
  dwsec(id, :) = dwsec_(1:4);
end

% 近傍解集合
[tfup, id] = max(upsec(:,PRM.SECDIM_WFS_TF));
if (tfup ~= tf0)
  xup = xvar;
  if (size(idvartarget, 1) == 1)
    xup(idvartarget(THICK_IDX)) = upsec(id, THICK_IDX);
  else
    xup(idvar) = tfup;
  end
end

[tfdw, id] = min(dwsec(:,PRM.SECDIM_WFS_TF));
if (tfdw ~= tf0)
  xdw = xvar;
  if (size(idvartarget, 1) == 1)
    xdw(idvartarget(THICK_IDX)) = dwsec(id, THICK_IDX);
  else
    xdw(idvar) = tfdw;
  end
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