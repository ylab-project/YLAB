function xlist = restore_girder_slratio(xlist0, member, matF, lmwfs, ...
  secmgr, options)
%restore_girder_slratio - 横補剛制約を満たす梁断面候補を生成
%
%   xlist = restore_girder_slratio(xlist0, member, matF, lmwfs, ...
%     secmgr, options) は、各候補の横補剛制約を満たす最寄りの梁断面を
%   選び、復元後の設計変数候補を返す。
%
%   入力引数:
%     xlist0 - 復元前の設計変数候補 [候補数×設計変数数]
%     member - 部材情報構造体
%     matF - 材料リストの基準強度 (N/mm2)
%     lmwfs - H形鋼梁の名目梁長 [nmwfs×1] (mm)
%     secmgr - SectionManagerインスタンス
%     options - 解析オプション
%
%   出力引数:
%     xlist - 復元後の設計変数候補 [候補数×設計変数数]

% 計算の準備
[nlist0, nx] = size(xlist0);
xcell = cell(nlist0,1);
is_wfs = member.girder.section_type == PRM.WFS;
idmwfs2s = member.property.idsec(member.girder.idme(is_wfs));
slr = genslr(member.girder);

% 細長比（保有耐力横補剛）の確保
if (nlist0==1)
  do_parallel = false;
else
  do_parallel = options.do_parallel;
end
if do_parallel
  parfor id=1:nlist0
    xcell{id} = restore_individual(xlist0(id,:), idmwfs2s, lmwfs, ...
      slr, matF, secmgr, options);
  end
else
  for id=1:nlist0
    xcell{id} = restore_individual(xlist0(id,:), idmwfs2s, lmwfs, ...
      slr, matF, secmgr, options);
  end
end

% 結果の整理
nlist = 0;
xlist = zeros(1000,nx);
for id=1:nlist0
  ne = size(xcell{id},1);
  xlist(nlist+1:nlist+ne,:) = xcell{id};
  nlist = nlist+ne;
end
xlist = xlist(1:nlist,:);
xlist = unique(xlist,'rows','stable');

return
end

%--------------------------------------------------------------------------
function xlist = restore_individual(xvar, idmwfs2s, lmg, slr, matF, ...
  secmgr, options)
%restore_individual - 1候補の横補剛制約を満たす梁断面を復元
%
%   xlist = restore_individual(xvar, idmwfs2s, lmg, slr, matF, ...
%     secmgr, options) は、横補剛制約に違反する代表断面を、その代表断面
%   が選べる候補断面のうち最寄りの許容断面へ置き換える。
%
%   入力引数:
%     xvar - 復元前の設計変数 [1×設計変数数]
%     idmwfs2s - H形鋼梁の各部材に対応する断面番号 [nmwfs×1]
%     lmg - H形鋼梁の各部材に対応する名目梁の長さ [nmwfs×1] (mm)
%     slr - 左右端の検定対象と補剛間隔
%     matF - 材料リストの基準強度 (N/mm2)
%     secmgr - SectionManagerインスタンス
%     options - 解析オプション
%
%   出力引数:
%     xlist - 復元後の設計変数候補 [0または1×設計変数数]

% 共通配列
scallop = options.girder_scallop_size;
idsec2srep = secmgr.idsec2srep;
idsrep2sec = secmgr.idsrep2sec;

% 初期化
xlist = [];

% 断面計算
secdim = secmgr.findNearestSection(xvar, options);
% 横補剛を検討するH形鋼梁の断面性能を部材順に求める。
msdimg = secdim(idmwfs2s,:);
sprop = calc_secprop(msdimg, PRM.WFS, scallop);

% 材料定数
Fs = secmgr.extractSectionMaterialF(secdim, matF);
Fg = Fs(idmwfs2s);

% 細長比制約の計算
conslr = calc_girder_stiffening(msdimg, sprop.A, sprop.Iz, sprop.Zy, ...
  sprop.Zpy, lmg, Fg, slr, options);
if all(conslr <= 0)
  return
end

% 制約に違反する断面ごとの復元操作
secdim_res = secdim;
for isg = unique(idmwfs2s(conslr>0))'
  % 該当断面
  sdim_ = secdim(isg,1:4);

  % 該当断面の代表断面が選べる候補断面の断面性能計算
  % （第7列は候補断面表の行番号）
  idslist_ = secdim(isg, PRM.MAPPED_SECDIM_SLIST);
  [sdimlist, idsection_] = secmgr.getValidSectionDimensionOfSrep(isg);
  n = size(sdimlist,1);
  sdimlist = [sdimlist(:,1:5) idslist_*ones(n,1) idsection_];
  sproplist = calc_secprop(sdimlist, PRM.WFS, scallop);
  Alist = sproplist.A;
  Izlist = sproplist.Iz;
  Zylist = sproplist.Zy;
  Zpylist = sproplist.Zpy;

  % 該当部材ごとの許容性確認
  isok = true(n,1);
  for iwfs = find(idmwfs2s==isg)'
    lmi = lmg(iwfs)*ones(n,1);
    Fi = Fg(iwfs)*ones(n,1);
    slri.istarget = repmat(slr.istarget(iwfs,:),n,1);
    slri.lb = repmat(slr.lb(iwfs,:),n,1);
    slri.lbmax = repmat(slr.lbmax(iwfs),n,1);
    conslr_ = calc_girder_stiffening(sdimlist, Alist, Izlist, ...
      Zylist, Zpylist, lmi, Fi, slri, options);
    isok = isok & conslr_ <= 0;
  end
  sdimlist_ = sdimlist(isok,:);
  % 許容断面がない代表断面は現在断面を維持する
  if isempty(sdimlist_)
    continue
  end
  sdim_res = find_feasible_section(sdim_, sdimlist_);

  % 代表断面に変換
  idsrep = idsec2srep(isg);
  idsec = idsrep2sec(idsrep);
  secdim_res(idsec,:) = sdim_res;
end
xlist = secmgr.findNearestXvar(secdim_res, options);

return

  function sdimcand_ = find_feasible_section(sdim_, sdimlist_)
  %find_feasible_section - 現在断面に最も近い許容断面を選択
  %
  %   sdimcand_ = find_feasible_section(sdim_, sdimlist_) は、
  %   許容断面の中から現在断面との寸法差が最小の断面を返す。
  %
  %   入力引数:
  %     sdim_ - 現在断面の寸法 [1×4]
  %     sdimlist_ - 許容断面の寸法と識別情報 [候補数×7]
  %
  %   出力引数:
  %     sdimcand_ - 選択した断面の寸法と識別情報 [1×7]

    ddd = pdist2(sdim_, sdimlist_(:,1:4));
    [~,idcand] = min(ddd);
    sdimcand_ = sdimlist_(idcand,:);

    return
  end
end
