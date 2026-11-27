function [xlist, xup, xdw, idvlist] = enumerateBrbV1(obj, xvar, idvar, ~)
%enumerateBrbV1 - 座屈拘束ブレースのV1値の近傍を設計変数の候補行へ展開する
%
%   [xlist, xup, xdw, idvlist] = enumerateBrbV1(obj, xvar, idvar, ~)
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

% BRB断面の変数IDを取得
idsec2var = obj.idMapper_.idsec2var;
idsec2shape = obj.idMapper_.idsec2shape;
idbrb2x = idsec2var(idsec2shape == PRM.BRB, 1:2);

if isempty(idvar)
  return
end

if all(idbrb2x(:, PRM.SECDIM_BRB_V1) ~= idvar)
  return
end

idslist = obj.idMapper_.getIdSlistofVar(idvar);
if isempty(idslist)
  return
end

% V1規格値を取得（配列対応）
nslist = length(idslist);
if nslist == 1
  % 単一リストはそのまま処理（最も効率的）
  V1st = obj.standardAccessor_.getStandardV1(idslist);
else
  % 複数リストはcell配列で結合
  values = cell(nslist, 1);
  for i = 1:nslist
    values{i} = obj.standardAccessor_.getStandardV1(idslist(i));
  end
  V1st = unique(vertcat(values{:}));
end

% 現在値
V1cur = xvar(idvar);
idst_cur = find(V1st == V1cur);

% 1サイズアップ
idst_up = idst_cur + 1;
if idst_up > length(V1st)
  idst_up = [];
end

% 1サイズダウン
idst_dw = idst_cur - 1;
if idst_dw < 1
  idst_dw = [];
end

% 近傍解集合
idst_ud = [idst_up idst_dw];
n = length(idst_ud);
nup = length(idst_up);
ndw = length(idst_dw);
xlist = repmat(xvar, n, 1);
for i = 1:n
  xlist(i, idvar) = V1st(idst_ud(i));
end
xup = xlist(1:nup, :);
xdw = xlist(nup+1:end, :);
idvlist.up = 1:nup;
idvlist.dw = nup+1:nup+ndw;

return
end
