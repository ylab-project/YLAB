function xlist = restore_girder_height_gap_ip(xlist0, idvlist, ...
  secmgr, isvar, options, sdlist)
%restore_girder_height_gap_ip - 梁せい差違反の整数計画による復元
%
%   xlist = restore_girder_height_gap_ip(xlist0, idvlist, secmgr,
%     isvar, options, sdlist) は、呼称または実寸の梁せい差を
%   改善した候補を返す。呼称による復元では選べる製品から選択し、
%   実寸を考慮するときは50 mm刻みの復元を用いる。
%
%   入力引数:
%     xlist0  - 変数値の候補リスト [nlist×nx]
%     idvlist - 直前に動かした変数のグローバルID（0=指定なし）
%     secmgr  - SectionManagerインスタンス
%     isvar   - 設計変数フラグ [nx×1]（偽=固定）
%     options - 共通オプション
%     sdlist  - 入力各行の選定断面。省略時は呼称の復元時に選定
%
%   出力引数:
%     xlist - 復元後の変数値候補

xlist = zeros(0,size(xlist0,2));
nominal = options.coptions.consider_girder_height_gap_var;
actual = options.coptions.consider_girder_height_gap_section;
if ~(nominal || actual) || isempty(xlist0) || isempty(secmgr.idHgap2sec)
  return
end

% 実寸が有効な場合は実寸の復元を優先する。
idgap2s = secmgr.idHgap2sec;
if ~actual
  if nargin < 6
    sdlist = secmgr.findNearestSectionList(xlist0, options);
  end
  xlist = restore_nominal(xlist0,idvlist,sdlist,secmgr,isvar,options);
  return
end

igapreq = ceil(options.reqHgap/50);
idgap2v = reshape(secmgr.idsec2var(idgap2s(:),1),size(idgap2s));

% 実寸の復元では従来どおり50 mm刻みの基点をまとめて解く。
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
xlist = xlist0(first,:);
[~, dir] = ismember(abs(idvlist(first)),vars);
dir = dir.*sign(idvlist(first));
ilb = ceil(secmgr.lb(vars)/50);
iub = ceil(secmgr.ub(vars)/50);
isfree = isvar(vars) > 0;
if size(ilist,1) > 1 && options.do_parallel
  parfor i = 1:size(ilist,1)
    ilist(i,:) = restore_individual(ilist(i,:),dir(i),ilb,iub, ...
      isfree,Dimat,igapreq);
  end
else
  for i = 1:size(ilist,1)
    ilist(i,:) = restore_individual(ilist(i,:),dir(i),ilb,iub, ...
      isfree,Dimat,igapreq);
  end
end
xlist(:,vars) = ilist*50;
xlist = unique(xlist,'rows','stable');

return
end

function x = restore_individual(x0, idvar, xlb, xub, isfree, Dmat, dreq)
%restore_individual - 実寸の復元で50 mm刻みの梁せいを求める
%
%   x = restore_individual(x0, idvar, xlb, xub, isfree, Dmat, dreq) は、
%   梁せい差の違反に緩和を許して1候補を解く。
%
%   入力引数:
%     x0, idvar - 基点の梁せいと直前の符号付き操作番号
%     xlb, xub, isfree - 設計変数の上下限と可変指定
%     Dmat, dreq - 差分行列と必要差。寸法の単位は50 mm
%
%   出力引数:
%     x - 復元後の梁せい（50 mm単位）

% 計算の準備
[m,n] = size(Dmat);
x0 = x0(:);

% x変化量の上限
dmax = 4;

% 緩和ペナルティ
M = 1000;

% 違反量計算
d0 = Dmat*x0;
dimax = max(abs(d0),dmax);

% --- 整数変数 ---
xpub = max(xub-x0,0);
xpub(xpub>dmax) = dmax;
xnub = max(-xlb+x0,0);
xnub(xnub>dmax) = dmax;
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
On = zeros(m,n);
Om = zeros(m,m);
Im = eye(m);
A = [Dmat -Dmat Om -diag(dimax) dreq*Im -Im Om; ...
  -Dmat Dmat Om dreq*Im -diag(dimax) Om -Im];
b = [-d0; d0];
Aeq = [On On Im Im Im Om Om];
beq = ones(m,1);
if idvar>0
  aaa = zeros(1,size(Aeq,2));
  aaa(abs(idvar)+n) = 1;
  Aeq = [Aeq; aaa];
  beq = [beq; 0];
elseif idvar<0
  aaa = zeros(1,size(Aeq,2));
  aaa(abs(idvar)) = 1;
  Aeq = [Aeq; aaa];
  beq = [beq; 0];
end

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
ny = length(y0);
% check1 = A*y-b;
% check2 = Aeq*y-beq;
opts = optimoptions("intlinprog","Display","off");
y = intlinprog(f,1:ny,A,b,Aeq,beq,lb,ub,y0,opts);
xp = y(1:n);
xn = y(n+1:2*n);
x = x0+xp-xn;
return
end

function xlist = restore_nominal(xlist0, idvlist, sdlist, secmgr, ...
  isvar, options)
%restore_nominal - 選定済み断面の呼称から梁せい差を復元する
%
%   xlist = restore_nominal(xlist0, idvlist, sdlist, secmgr, ...
%     isvar, options) は同じ復元条件をまとめて解く。
%
%   入力引数:
%     xlist0, idvlist - 入力候補と直前に操作した変数の符号付き番号
%     sdlist - 入力候補に対応する選定断面
%     secmgr, isvar, options - 断面管理、可変指定、計算条件
%
%   出力引数:
%     xlist - 呼称の梁せい差が改善する候補

xlist = zeros(0,size(xlist0,2));
idgap2sec = secmgr.idHgap2sec;
[idsec, ~, pair] = unique(idgap2sec(:));
idvar = secmgr.idsec2var(idsec,PRM.SECDIM_WFS_H);
isvar = isvar(:);
free = isvar(idvar) > 0;
[vars, first, group] = unique(idvar(free));
nv = numel(vars);
if nv == 0 || options.reqHgap <= options.tolHgap
  return
end

% 可変端は同じ梁せい変数を共有する。固定端は実際の製品が
% 異なり得るため、同じ変数でも断面ごとの呼称を使う。
ids = find(free);
sections = [idsec(ids(first)); idsec(~free)];
node = zeros(size(idsec));
node(free) = group;
node(~free) = nv + (1:nnz(~free));
pairs = sort(reshape(node(pair),size(idgap2sec)),2);
pairs = pairs(pairs(:,1) ~= pairs(:,2),:);
if isempty(pairs)
  return
end
[pairs, ~, group] = unique(pairs,'rows');
weights = accumarray(group,1);

cands = cell(nv,1);
for i = 1:nv
  v = vars(i);
  H = secmgr.neighborSearcher.getNominalHofVar(v);
  cands{i} = H(H >= secmgr.lb(v) & H <= secmgr.ub(v));
end

% 梁幅や板厚だけが違う行では求解を共用し、元の各行に解を戻す。
nlist = size(xlist0,1);
H = zeros(nlist,numel(sections));
for i = 1:nlist
  H(i,:) = secmgr.secList.getSelectedHnominal(sdlist(sections,:,i));
end
[~, dir] = ismember(abs(idvlist(:)),vars);
[seeds, ~, group] = unique([H dir.*sign(idvlist(:))],'rows');
nseed = size(seeds,1);
sol = nan(nseed,nv);
lpopt = optimoptions('intlinprog','Display','off', ...
  'RelativeGapTolerance',0,'AbsoluteGapTolerance',0);
nworkers = 0;
if nseed > 1 && options.do_parallel
  nworkers = Inf;
end
parfor (i = 1:nseed, nworkers)
  seed = seeds(i,:);
  sol(i,:) = restore_pairs(seed(1:end-1)',seed(end),cands,pairs, ...
    weights,options,lpopt);
end
keep = ~isnan(sol(group,1));
xlist = xlist0(keep,:);
xlist(:,vars) = sol(group(keep),:);
xlist = unique(xlist,'rows','stable');

return
end

function hsol = restore_pairs(H, dir, cands, pairs, weights, options, ...
  lpopt)
%restore_pairs - 呼称の梁せい差の違反量と変更量を順に最小化する
%
%   hsol = restore_pairs(H, dir, cands, pairs, weights, options, ...
%     lpopt) は、全対を満たす解を優先し、部分改善も候補にする。
%
%   入力引数:
%     H, dir - 基点の呼称 [mm] と直前の操作方向
%     cands - 可変梁せいごとの製品呼称
%     pairs, weights - 端点の組と各組に対応する実断面対の数
%     options, lpopt - 梁せい差と整数計画の設定
%
%   出力引数:
%     hsol - 可変端の呼称。改善する候補がない場合はNaN

nv = numel(cands);
hsol = nan(1,nv);
[~, gap] = calc_girder_height_gap_section(H,pairs,options);
viol0 = weights' * max(options.reqHgap-gap,0);
if viol0 == 0
  return
end
for i = 1:nv
  vals = cands{i}(:);
  if options.do_limit_girder_height_restore_step
    vals = vals(abs(vals-H(i)) <= 200);
  end
  if dir == i
    vals = vals(vals >= H(i));
  elseif dir == -i
    vals = vals(vals <= H(i));
  end
  if isempty(vals)
    return
  end
  cands{i} = vals;
end
% 固定端では基点の製品呼称だけを選べる。
cands = [cands; num2cell(H(nv+1:end))];
nvals = cellfun(@numel,cands);
id = repelem((1:numel(H))',nvals);
values = vertcat(cands{:});
nz = numel(values);
Aeq = sparse(id,(1:nz)',1,numel(H),nz);
beq = ones(numel(H),1);
cost = abs(values-H(id));
ngap = size(pairs,1);
edges = cell(ngap,1);
for i = 1:ngap
  [a,b] = ndgrid(find(id==pairs(i,1)),find(id==pairs(i,2)));
  ab = [a(:) b(:)];
  [~, gap] = calc_girder_height_gap_section(values,ab,options);
  bad = gap < options.reqHgap;
  edges{i} = [ab(bad,:) options.reqHgap-gap(bad) repmat(i,nnz(bad),1)];
end
edges = vertcat(edges{:});
nr = size(edges,1);
rows = (1:nr)';
A = sparse([rows; rows],reshape(edges(:,1:2),[],1),1,nr,nz);
lb = zeros(nz,1);
ub = ones(nz,1);
[z, ~, flag] = intlinprog(cost,1:nz,A,ones(nr,1),Aeq,beq,lb,ub,lpopt);

% 全対を満たせない場合は各対に違反量を持たせる。選んだ呼称の
% 組だけに正の下限がかかり、同じ組の実断面対数を重みに使う。
if flag == -2
  c = edges(:,3);
  A = [spdiags(c,0,nr,nr)*A sparse(rows,edges(:,4),-1,nr,ngap)];
  Aeq = [Aeq sparse(numel(H),ngap)];
  lb = [lb; zeros(ngap,1)];
  ub = [ub; repmat(options.reqHgap,ngap,1)];
  f = [zeros(nz,1); weights];
  [z, ~, flag] = intlinprog(f,1:nz,A,c,Aeq,beq,lb,ub,lpopt);
  if flag == 1
    % 達成した違反量以下で変更量が最小の解を求める。
    first = z;
    chosen = values(first(1:nz)>0.5);
    [~, gap] = calc_girder_height_gap_section(chosen,pairs,options);
    v = weights' * max(options.reqHgap-gap,0);
    if v >= viol0
      return
    end
    [z, ~, flag] = intlinprog([cost; zeros(ngap,1)],1:nz,[A; f'], ...
      [c; v],Aeq,beq,lb,ub,lpopt);
    if ~ismember(flag,[1 2])
      z = first;
      flag = 1;
    end
  end
end
if ismember(flag,[1 2])
  take = z(1:nz) > 0.5;
  if isequal(id(take),(1:numel(H))')
    chosen = values(take);
    [~, gap] = calc_girder_height_gap_section(chosen,pairs,options);
    if weights' * max(options.reqHgap-gap,0) < viol0
      hsol = chosen(1:nv)';
    end
  end
end

return
end
