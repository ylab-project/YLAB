function xlist = restore_girder_height_gap_section(xlist0, idvlist, ...
  secmgr, isvar, options)
%restore_girder_height_gap_section - 実寸の梁せい差違反を復元する
%
%   xlist = restore_girder_height_gap_section(xlist0, idvlist, secmgr,
%     isvar, options) は、梁せいの設計変数を50 mm刻みで動かし、
%   梁せい差の違反を緩和量付きの整数計画で解いた候補を返す。
%
%   入力引数:
%     xlist0  - 変数値の候補リスト [nlist×nx]
%     idvlist - 直前に動かした変数の符号付きグローバルID [nlist×1]
%               （正は増加、負は減少、0=指定なし）
%     secmgr  - SectionManagerインスタンス
%     isvar   - 設計変数フラグ [nx×1]（偽=固定）
%     options - 共通オプション
%
%   出力引数:
%     xlist - 復元後の変数値候補 [nlist×nx]（対象なしは0行）

xlist = zeros(0,size(xlist0,2));
if isempty(xlist0)
  return
end

igapreq = ceil(options.reqHgap/50);
idgap2s = secmgr.idHgap2sec;
idgap2v = reshape(secmgr.idsec2var(idgap2s(:),PRM.SECDIM_WFS_H), ...
  size(idgap2s));

% 50 mm刻みの基点をまとめて解く。
vars = unique(idgap2v(:));
[~, pair] = ismember(idgap2v,vars);
np = size(pair,1);
nv = numel(vars);
Dimat = zeros(np,nv);
for i = 1:np
  Dimat(i,pair(i,:)) = [1 -1];
end
[ilist, first] = unique(ceil(xlist0(:,vars)/50),'rows');
gap = Dimat*ilist';
target = any(gap ~= 0 & abs(gap) < igapreq,1);
ilist = ilist(target,:);
first = first(target);
if isempty(first)
  return
end
xlist = xlist0(first,:);
% 直前に動かした変数を vars 内の位置に直し、操作の向きを符号で表す。
[~, idvar] = ismember(abs(idvlist(first)),vars);
idvar = idvar.*sign(idvlist(first));
ilb = ceil(secmgr.lb(vars)/50);
iub = ceil(secmgr.ub(vars)/50);
isfree = isvar(vars) > 0;
lpopt = optimoptions('intlinprog','Display','off');
if size(ilist,1) > 1 && options.do_parallel
  parfor i = 1:size(ilist,1)
    ilist(i,:) = restore_individual(ilist(i,:),idvar(i),ilb,iub, ...
      isfree,Dimat,igapreq,lpopt);
  end
else
  for i = 1:size(ilist,1)
    ilist(i,:) = restore_individual(ilist(i,:),idvar(i),ilb,iub, ...
      isfree,Dimat,igapreq,lpopt);
  end
end
xlist(:,vars) = ilist*50;
xlist = unique(xlist,'rows','stable');

return
end

%--------------------------------------------------------------------------
function x = restore_individual(x0, idvar, xlb, xub, isfree, Dmat, ...
  dreq, lpopt)
%restore_individual - 50 mm刻みの梁せいで1候補の梁せい差を復元する
%
%   x = restore_individual(x0, idvar, xlb, xub, isfree, Dmat, ...
%     dreq, lpopt) は、梁せい差の違反に緩和を許して1候補を解く。
%
%   入力引数:
%     x0     - 基点の梁せい [1×nv]（50 mm単位）
%     idvar  - 直前に操作した変数の符号付きの位置（0=指定なし）
%     xlb    - 梁せいの下限 [nv×1]（50 mm単位）
%     xub    - 梁せいの上限 [nv×1]（50 mm単位）
%     isfree - 可変の梁せいか [nv×1]
%     Dmat   - 梁せい差の対ごとの差分行列 [np×nv]
%     dreq   - 必要な梁せい差（50 mm単位）
%     lpopt  - 整数計画の設定
%
%   出力引数:
%     x - 復元後の梁せい [nv×1]（50 mm単位）

% 計算の準備
[m,n] = size(Dmat);
x0 = x0(:);

% x変化量の上限（50 mm単位）
dmax = PRM.GIRDER_HEIGHT_GAP_RESTORE_MAX_STEP/50;

% 緩和ペナルティ
M = 1000;

% 違反量計算
d0 = Dmat*x0;
dimax = max(abs(d0),dmax);

% --- 整数変数 ---
xpub = min(max(xub-x0,0),dmax);
xnub = min(max(x0-xlb,0),dmax);
% 固定変数は動かさない（変化量上限を0にピン止め）
xpub(~isfree) = 0;
xnub(~isfree) = 0;

% 初期値
xp = zeros(n,1);
xn = zeros(n,1);

% --- 緩和変数 ---
rpub = zeros(m,1);
rnub = zeros(m,1);
r1 = d0;
r2 = dreq-d0;
iddd = 0<d0 & d0<dreq;
rpub(iddd&r1<=r2) = r1(iddd&r1<=r2);
rnub(iddd&r1>=r2) = r2(iddd&r1>=r2);
r1 = dreq+d0;
r2 = -d0;
iddd = 0>d0 & d0>-dreq;
rpub(iddd&r1<=r2) = r1(iddd&r1<=r2);
rnub(iddd&r1>=r2) = r2(iddd&r1>=r2);

% 初期値
rp = rpub;
rn = rnub;

% --- 制約変数 ---
s0 = zeros(m,1);
sp = zeros(m,1);
sn = zeros(m,1);
s0(-rn<=d0&d0<=rp) = 1;
sp(dreq-rn<=d0) = 1;
sn(d0<=-dreq+rp) = 1;

% --- 係数行列 ---
On = sparse(m,n);
Om = sparse(m,m);
Im = speye(m);
A = [Dmat -Dmat Om -spdiags(dimax,0,m,m) dreq*Im -Im Om; ...
  -Dmat Dmat Om dreq*Im -spdiags(dimax,0,m,m) Om -Im];
b = [-d0; d0];
Aeq = [On On Im Im Im Om Om];
beq = ones(m,1);

% --- 目的関数 ---
en = ones(n,1);
em = ones(m,1);
on = zeros(n,1);
om = zeros(m,1);
f = [en; en; om; om; om; M*em; M*em;];

% --- 求解 ---
y0 = [xp; xn; s0; sp; sn; rp; rn];
lb = [on; on; om; om; om; om; om];
ub = [xpub; xnub; em; em; em; rpub; rnub];
% 直前に増やした変数は減少量 xn を、減らした変数は増加量 xp を0にする。
if idvar~=0
  ub(abs(idvar)+n*(idvar>0)) = 0;
end
ny = length(y0);
y = intlinprog(f,1:ny,A,b,Aeq,beq,lb,ub,y0,lpopt);
xp = y(1:n);
xn = y(n+1:2*n);
x = x0+xp-xn;

return
end
