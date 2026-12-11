function xlist = restore_girder_height_gap_var(xlist0, sdlist, ...
  idvlist, secmgr, isvar, options)
%restore_girder_height_gap_var - 呼称の梁せい差違反を整数計画で復元する
%
%   xlist = restore_girder_height_gap_var(xlist0, sdlist, idvlist,
%     secmgr, isvar, options) は、選定断面の呼称から梁せい差を求め、
%   可変の梁せい変数が選べる製品の呼称から、違反量、変更量の順に
%   最小化した候補を返す。違反量が減らない入力行の候補は返さない。
%
%   入力引数:
%     xlist0  - 変数値の候補リスト [nlist×nx]
%     sdlist  - 候補ごとの選定断面 [nsec×7×nlist]
%     idvlist - 直前に動かした変数の符号付きグローバルID [nlist×1]
%               （正は増加、負は減少、0=指定なし）
%     secmgr  - SectionManagerインスタンス
%     isvar   - 設計変数フラグ [nx×1]（偽=固定）
%     options - 共通オプション
%
%   出力引数:
%     xlist - 呼称の梁せい差が改善する候補 [nlist×nx]（対象なしは0行）

xlist = zeros(0,size(xlist0,2));
idgap2sec = secmgr.idHgap2sec;
if isempty(xlist0)
  return
end
[idsec, ~, pair] = unique(idgap2sec(:));
idvar = secmgr.idsec2var(idsec,PRM.SECDIM_WFS_H);
isvar = isvar(:);
free = isvar(idvar) > 0;
[vars, first, ids2x] = unique(idvar(free));
nv = numel(vars);
if nv == 0
  return
end

% 可変端は同じ梁せい変数を共有する。固定端は実際の製品が
% 異なり得るため、同じ変数でも断面ごとの呼称を使う。整数計画には、
% 梁せいを動かせる可変端を含む組だけを入れる。
ids = find(free);
sections = [idsec(ids(first)); idsec(~free)];
node = zeros(size(idsec));
node(free) = ids2x;
node(~free) = nv + (1:nnz(~free));
pairs = sort(reshape(node(pair),size(idgap2sec)),2);
pairs = pairs(pairs(:,1) ~= pairs(:,2) & pairs(:,1) <= nv,:);
if isempty(pairs)
  return
end
[pairs, ~, idg2p] = unique(pairs,'rows');
weights = accumarray(idg2p,1);

% 直前に動かした変数を vars 内の位置に直し、操作の向きを符号で表す。
[~, idvx] = ismember(abs(idvlist(:)),vars);
idvx = idvx.*sign(idvlist(:));

% 梁幅や板厚だけが違う行では求解を共用し、元の各行に解を戻す。
nlist = size(xlist0,1);
ns = numel(sections);
H = secmgr.secList.getSelectedHnominal(reshape( ...
  permute(sdlist(sections,:,:),[1 3 2]),ns*nlist,[]));
H = reshape(H,ns,nlist)';
[conds, ~, idl2c] = unique([H idvx],'rows');
ncond = size(conds,1);

% 求解条件ごとに基点の重み付き違反量を求める。
viol0 = zeros(ncond,1);
for i = 1:ncond
  viol0(i) = calc_weighted_violation(conds(i,1:end-1)',pairs, ...
    weights,options);
end
idsolve = find(viol0 > 0);
if isempty(idsolve)
  return
end

cands = cell(nv,1);
for i = 1:nv
  cands{i} = secmgr.neighborSearcher.getNominalHofVar(vars(i));
end
% 違反量と変更量の最小値を厳密に求めるため、目的関数のギャップによる
% 早期終了を無効にする。時間上限は restore_pairs の各段で共有する。
lpopt = optimoptions('intlinprog','Display','off', ...
  'RelativeGapTolerance',0,'AbsoluteGapTolerance',0, ...
  'MaxTime',PRM.GIRDER_HEIGHT_GAP_RESTORE_MAX_TIME);
% 違反のある求解条件だけを残して解く。
conds = conds(idsolve,:);
viol0 = viol0(idsolve);
nsolve = numel(idsolve);
solved = nan(nsolve,nv);
if nsolve > 1 && options.do_parallel
  parfor k = 1:nsolve
    row = conds(k,:);
    solved(k,:) = restore_pairs(row(1:end-1)',row(end),viol0(k),cands, ...
      pairs,weights,options,lpopt);
  end
else
  for k = 1:nsolve
    row = conds(k,:);
    solved(k,:) = restore_pairs(row(1:end-1)',row(end),viol0(k),cands, ...
      pairs,weights,options,lpopt);
  end
end
sol = nan(ncond,nv);
sol(idsolve,:) = solved;
keep = ~isnan(sol(idl2c,1));
xlist = xlist0(keep,:);
xlist(:,vars) = sol(idl2c(keep),:);
xlist = unique(xlist,'rows','stable');

return
end

%--------------------------------------------------------------------------
function hsol = restore_pairs(H, idvx, viol0, cands, pairs, weights, ...
  options, lpopt)
%restore_pairs - 呼称の梁せい差の違反量と変更量を順に最小化する
%
%   hsol = restore_pairs(H, idvx, viol0, cands, pairs, weights, ...
%     options, lpopt) は、全対を満たす解を優先し、部分改善も候補に
%   する。整数計画の各段は時間上限を共有し、打ち切り時の整数解も使う。
%
%   入力引数:
%     H       - 基点の呼称 [ns×1] (mm)。先頭のnv個が可変端
%     idvx    - 直前に操作した変数の符号付きの位置（0=指定なし）
%     viol0   - 基点の重み付き違反量 (mm)
%     cands   - 可変端ごとの製品の呼称 {nv×1} (mm)
%     pairs   - 可変端を含む端点の組 [np×2]
%     weights - 組ごとの実断面の対の数 [np×1]
%     options - 共通オプション
%     lpopt   - 整数計画の設定
%
%   出力引数:
%     hsol - 可変端の呼称 [1×nv] (mm)。改善する候補がない場合はNaN

nv = numel(cands);
hsol = nan(1,nv);
for i = 1:nv
  vals = cands{i}(:);
  if options.do_limit_girder_height_restore_step
    vals = vals(abs(vals-H(i)) <= PRM.GIRDER_HEIGHT_GAP_RESTORE_MAX_STEP);
  end
  if idvx == i
    vals = vals(vals >= H(i));
  elseif idvx == -i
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
% 端点ごとの選択肢は values の連続した範囲にある。
iend = cumsum(nvals);
istart = iend-nvals+1;
ngap = size(pairs,1);
edges = cell(ngap,1);
for i = 1:ngap
  [a,b] = ndgrid(istart(pairs(i,1)):iend(pairs(i,1)), ...
    istart(pairs(i,2)):iend(pairs(i,2)));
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
timer = tic;
[z, ~, flag] = intlinprog(cost,1:nz,A,ones(nr,1),Aeq,beq,lb,ub,lpopt);

% 全対を満たせない場合は各対に違反量を持たせる。選んだ呼称の
% 組だけに正の下限がかかり、同じ組の実断面対数を重みに使う。
if flag == -2
  remaining = PRM.GIRDER_HEIGHT_GAP_RESTORE_MAX_TIME - toc(timer);
  if remaining <= 0
    return
  end
  lpopt.MaxTime = remaining;
  c = edges(:,3);
  A = [spdiags(c,0,nr,nr)*A sparse(rows,edges(:,4),-1,nr,ngap)];
  Aeq = [Aeq sparse(numel(H),ngap)];
  lb = [lb; zeros(ngap,1)];
  ub = [ub; repmat(options.reqHgap,ngap,1)];
  f = [zeros(nz,1); weights];
  [z, ~, flag] = intlinprog(f,1:nz,A,c,Aeq,beq,lb,ub,lpopt);
  if ismember(flag,[1 2])
    % 達成した違反量以下で変更量が最小の解を求める。
    v = calc_weighted_violation(values(z(1:nz)>0.5),pairs,weights,options);
    if v >= viol0
      return
    end
    remaining = PRM.GIRDER_HEIGHT_GAP_RESTORE_MAX_TIME - toc(timer);
    if remaining > 0
      lpopt.MaxTime = remaining;
      [z2, ~, flag2] = intlinprog([cost; zeros(ngap,1)],1:nz, ...
        [A; f'],[c; v],Aeq,beq,lb,ub,lpopt);
      if ismember(flag2,[1 2])
        z = z2;
      end
    end
  end
end
if ismember(flag,[1 2])
  take = z(1:nz) > 0.5;
  if isequal(id(take),(1:numel(H))')
    chosen = values(take);
    if calc_weighted_violation(chosen,pairs,weights,options) < viol0
      hsol = chosen(1:nv)';
    end
  end
end

return
end

%--------------------------------------------------------------------------
function viol = calc_weighted_violation(H, pairs, weights, options)
%calc_weighted_violation - 呼称の梁せい差の重み付き違反量を求める
%
%   viol = calc_weighted_violation(H, pairs, weights, options) は、
%   端点の組ごとの梁せい差の不足量に、実断面の対の数を掛けて合計する。
%
%   入力引数:
%     H       - 端点ごとの呼称 [ns×1] (mm)
%     pairs   - 端点の組 [np×2]
%     weights - 組ごとの実断面の対の数 [np×1]
%     options - 共通オプション（reqHgap、tolHgap）
%
%   出力引数:
%     viol - 重み付き違反量 (mm)

[~, gap] = calc_girder_height_gap_section(H,pairs,options);
viol = weights' * max(options.reqHgap-gap,0);

return
end
