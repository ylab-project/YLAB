function [xlist, xup, xdw, idvlist] = enumerateNeighborB(obj, xvar, ...
  idvar, ~)
%enumerateNeighborB - フランジ幅Bの近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvlist] = enumerateNeighborB(obj, xvar, idvar, ~)
%   は、上側、下側の順に対象変数だけを変更した候補行を返す。
%
%   入力引数:
%     obj     - SectionNeighborSearcherインスタンス
%     xvar    - 現在の変数値 [1×nx]
%     idvar   - 対象変数ID（空なら候補なし）
%     options - 共通オプション（未使用）
%
%   出力引数:
%     xlist   - 上下の候補行 [n×nx]
%     xup     - 上側の候補行 [nup×nx]
%     xdw     - 下側の候補行 [ndw×nx]
%     idvlist - 上下の候補行番号（up, dw）

% 対象かチェック
nx = length(xvar);
xlist = zeros(0, nx);
xup = zeros(0, nx);
xdw = zeros(0, nx);

% WFS断面の変数IDを取得
idsec2var = obj.idMapper_.idsec2var;
idsec2shape = obj.idMapper_.idsec2shape;
idwfs2x = idsec2var(idsec2shape == PRM.WFS, 1:4);

if isempty(idvar)
  return
end

if all(idwfs2x(:,PRM.SECDIM_WFS_B) ~= idvar)
  return
end

% 計算準備
idslist = obj.idMapper_.getIdSlistofVar(idvar);
if isempty(idslist)
  return
end

% B公称値を取得（配列対応）
nslist = length(idslist);
if nslist == 1
  % 単一リストはそのまま処理（最も効率的）
  Bnset = obj.standardAccessor_.getNominalB(idslist);
else
  % 複数リストはcell配列で結合
  values = cell(nslist, 1);
  for i = 1:nslist
    values{i} = obj.standardAccessor_.getNominalB(idslist(i));
  end
  Bnset = unique(vertcat(values{:}));
end

% 現在値
B0 = xvar(idvar);
idst0 = find(Bnset == B0);

% 1サイズアップ
idstup = idst0 + 1;
if idstup > length(Bnset)
  idstup = [];
end

% 1サイズダウン
idstdw = idst0 - 1;
if idstdw < 1
  idstdw = [];
end

% 近傍解集合
idstud = [idstup idstdw];
n = length(idstud);
nup = length(idstup);
ndw = length(idstdw);
xlist = repmat(xvar, n, 1);
for i = 1:n
  xlist(i, idvar) = Bnset(idstud(i));
end
xup = xlist(1:nup, :);
xdw = xlist(nup+1:end, :);
idvlist.up = 1:nup;
idvlist.dw = nup+1:nup+ndw;

return
end