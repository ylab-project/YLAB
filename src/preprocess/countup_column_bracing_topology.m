function column_bracing = countup_column_bracing_topology(com)
%countup_column_bracing_topology - 柱の補剛点と両端の接続部材を求める
%
%   column_bracing = countup_column_bracing_topology(com) は、名目柱の
%   内部の補剛点と柱頭・柱脚に接続する柱と梁の番号を求める。
%   柱の分割を変更したときは、新しい部材番号で求め直す。
%
%   入力引数:
%     com - 共通オブジェクト
%
%   出力引数:
%     column_bracing - 柱の補剛点と接続部材番号 (struct)
%       .mca, .mcb - 柱頭・柱脚に続く柱の部材番号 [nnmc×1 cell]
%       .mga, .mgb - 柱頭・柱脚の梁の部材番号 [nnmc×2 cell]
%                    第2添字は梁の方向（PRM.X、PRM.Y）
%       .x - X方向で補剛点となる内部境界 [nnmc×(maxseg-1) logical]
%       .y - Y方向で補剛点となる内部境界 [nnmc×(maxseg-1) logical]
%
%   備考:
%     - 列kは名目柱のk番目セグメント上端の境界に対応する
%     - セグメント数が少ない名目柱の余剰列はfalseで埋める
%     - 補剛点の軸座標は形状更新後の部材長から分析層で生成する

% 共通配列
nominal_column = com.nominal.column;
idnmc2mc = nominal_column.idmec;
idmc2m = com.member.column.idme;
mtype = com.member.property.type;
js = com.member.property.idnode1;
je = com.member.property.idnode2;
isxdir = com.cgsr.isxdir_member;
isydir = com.cgsr.isydir_member;
onfg_x = com.member.column.onfg_x;
onfg_y = com.member.column.onfg_y;

% 定数
nnmc = size(idnmc2mc, 1);
nbound = max(1, size(idnmc2mc, 2) - 1);

braced_x = false(nnmc, nbound);
braced_y = false(nnmc, nbound);

% 上下の柱は両方向で共通とし、梁は方向別に部材番号順に並べる。
immm = 1:numel(mtype);
mca = cell(nnmc, 1);
mcb = cell(nnmc, 1);
mga = cell(nnmc, 2);
mgb = cell(nnmc, 2);
for inmc = 1:nnmc
  nseg = nnz(idnmc2mc(inmc, :));
  imcs = idnmc2mc(inmc, 1:nseg);

  % 名目柱を構成する全区間を除く。上階柱は柱頭から始まる柱、
  % 下階柱は柱脚で終わる柱に限り、同じ側の端を共有する隣柱を除く。
  idme = idmc2m(imcs);
  jsi = js(idme(1));
  jei = je(idme(end));
  isself = false(size(mtype));
  isself(idme) = true;
  mca{inmc} = immm(js==jei & mtype==PRM.COLUMN & ~isself);
  mcb{inmc} = immm(je==jsi & mtype==PRM.COLUMN & ~isself);
  mga{inmc, PRM.X} = immm((js==jei | je==jei) & isxdir);
  mga{inmc, PRM.Y} = immm((js==jei | je==jei) & isydir);
  mgb{inmc, PRM.X} = immm((js==jsi | je==jsi) & isxdir);
  mgb{inmc, PRM.Y} = immm((js==jsi | je==jsi) & isydir);

  for k = 1:nseg-1
    % 境界節点はk番目セグメントの上端
    node = je(idme(k));
    is_at_node = js == node | je == node;

    % 上側セグメントの基礎梁接続も補剛点として扱う
    braced_x(inmc, k) = any(is_at_node & isxdir) || onfg_x(imcs(k+1));
    braced_y(inmc, k) = any(is_at_node & isydir) || onfg_y(imcs(k+1));
  end
end

column_bracing.x = braced_x;
column_bracing.y = braced_y;
column_bracing.mca = mca;
column_bracing.mcb = mcb;
column_bracing.mga = mga;
column_bracing.mgb = mgb;

return
end
