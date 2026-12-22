function [cvec, result, restoration, rank_rc_girder] = ...
  analysis_constraint(xvar, secdim, com, options)
%analysis_constraint - 構造解析を実行し制約条件を評価する
%
%   [cvec, result, restoration, rank_rc_girder] =
%     analysis_constraint(xvar, secdim, com, options) は、
%   フレーム解析を実行し、許容応力度比・層間変形・幅厚比等の
%   制約を評価して制約値ベクトルを返す。評価対象の制約は
%   options.coptions で制御する。
%
%   入力引数:
%     xvar    - 設計変数ベクトル [nvar×1]
%     secdim  - xvar に対応する断面寸法 [nsec×7]
%     com     - 評価断面でupdate_frame_dataを適用済みの共通データ
%     options - 解析オプション構造体
%
%   出力引数:
%     cvec        - 制約値ベクトル [1×ncon]（正の値が制約違反）
%     result      - 詳細結果。復元用データを返すときは探索用の項目のみ
%     restoration - 復元用データ構造体
%     rank_rc_girder - LSFR開始時に保存する名目梁のRC梁種別 [nng×1]
%
%   備考:
%     - secdim は呼び出し元が xvar に対応させて渡す。本関数は両者の
%       対応を検査せず、断面を選び直さない。設計変数だけを渡す
%       呼び出し元は analysis_constraint_xvar を使う。
%     - 関連関数: analysis_constraint_xvar, analysis_frame,
%       eval_nominal_allowable_stress_ratio

% 共通定数の取得
nme = com.nme;                                % 部材数

% ID配列の取得
idn2st = com.node.idstory;                    % 節点→層番号
idc2n = [com.member.column.idnode1 ...        % 柱→節点番号 [nc×2]
  com.member.column.idnode2];
idfl2s = com.floor.idstory;                   % 階→層番号
idm2n = [com.member.property.idnode1 ...      % 部材→節点番号 [nme×2]
  com.member.property.idnode2];
idmg2m = com.member.girder.idme;              % 梁→部材番号
idmc2m = com.member.column.idme;              % 柱→部材番号
idmwfs2m = com.member.girder.idme(...         % H形梁→部材番号
  com.member.girder.section_type==PRM.WFS);
idm2s = com.member.property.idsec;            % 部材→断面番号
idmc2st = com.member.column.idstory;          % 柱→層番号
idncgsr = com.cgsr.idnode;                    % 柱梁耐力比評価節点番号

height_smooth = com.height_smooth;      % 梁せい平滑化固定データ

% 共通配列の取得
dmax = 200;   % 層間変形角の制限値（1/dmax）
gdmax = 300;  % 梁たわみの制限値（1/gdmax）
idvarDgap = com.Dgap.idvar;                   % 柱外径差評価用変数番号
idsecHgap = com.Hgap.idsec;                   % 梁せい差評価用断面番号
lcdir = com.loadcase.dir;                     % 荷重ケースの方向
mtype = com.member.property.type;             % 部材タイプ
mstype = com.member.property.section_type;    % 部材断面タイプ
idme2stype = com.member.property.section_type; % 部材→断面タイプ
M0 = com.M0;                                   % 付加曲げモーメント
secmgr = com.secmgr;                          % 断面管理オブジェクト
nominal = com.nominal;                         % 名目部材データ
idmg2mng = com.member.girder.idnominal;       % 梁→名目梁番号
idmc2mnc = com.member.column.idnominal;       % 柱→名目柱番号

% 細長比計算用データ
slr = genslr(com.member.girder);

% オプション設定と変数ベクトル化
coptions = options.coptions;                  % 制約オプション
xvar = xvar(:);                               % 設計変数を列ベクトルに

%% マトリクス解析
[msprop, dvec, dnode, felement, ignored_moment, stn, stcn, ...
  Mc, C, vix, viy, rvec, rs, dfn, rvec0, rs0, rs_analysis0, ...
  Mc0, dfn0, state, sw, lf, lr, lmem, lnm, lb, Iy, Iz, gphiI, ...
  gphiAs, gphiAn, cphiI, cbs, baseline, node, story, floor, Cng, Cnc, ...
  nomgc, Fs, isSNsec, joint_stiff, recovery] = analysis_frame( ...
  secdim, com, options);
lm = lmem.stiff;
lm_weight = lmem.weight;

% 方向余弦を更新後の node 座標から再計算
[cxl, cyl] = update_member_cosine(com.member.girder, com.member.column, ...
  com.member.brace, com.member.horizontal_brace, node);

% 梁剛比の平面振れ角重み（柱座屈長さ係数算定用）
% SS7互換: 水平面内の振れ角のみ cos2θ を乗じ、鉛直傾きは考慮しない
[wgx, wgy] = calc_plane_direction_weights(cxl);
isxdir_member = com.cgsr.isxdir_member;
isydir_member = com.cgsr.isydir_member;

% 解析結果から断面諸元を取得
A = msprop.A;                                 % 断面積
Zy = msprop.Zy;                              % 弾性断面係数（Y軸）
Zpy = msprop.Zpy;                            % 塑性断面係数（Y軸）
Zpz = msprop.Zpz;                            % 塑性断面係数（Z軸）
Em = msprop.E;                               % ヤング率
Fm = msprop.F;                               % 基準強度

% H形梁の断面諸元を取得
Ag = A(idmwfs2m);                            % 断面積
Izg = Iz(idmwfs2m);                          % 断面二次モーメント（Z軸）
Zyg = Zy(idmwfs2m);                          % 弾性断面係数（Y軸）
Zpyg = Zpy(idmwfs2m);                        % 塑性断面係数（Y軸）
Fg = Fm(idmwfs2m);                           % 基準強度

% 梁たわみ計算用のモーメント
M0sw = M0+sw.M0;                             % 付加曲げ＋自重モーメント

% H形鋼の断面寸法（H×B×tw×tf×r）
msdim = secdim(idm2s,1:5);
msdimwfs = msdim(idme2stype==PRM.WFS,:);

% 階高データ
column_floor_height = com.member.column.floor_height;

% 柱座屈長さはX・Y両構面で梁の鉛直面内の結合状態を使う。
mejoint = PRM.FIX*ones(nme,2);
mejoint(idmg2m,:) = get_girder_end_joint(com.member.girder);
isgmirrored = com.member.girder.ismirrored;  % 梁の左右反転フラグ

% 名目ブレースごとの水平力成分Q
Qnb = calc_Q_nominal_brace(com, rs_analysis0, cxl, cyl);

% 各名目ブレースが跨ぐ階（多層ブレースの水平力を跨ぐ各階に計上する
% ため、βおよび水平力分担表 writer が共通参照する）
brace_in_story = calc_brace_story_membership(com);

% 水平力分担表相当の階別・フレーム別集計（柱座屈長さ補正βと水平力
% 分担表出力が共通参照する）。出力でも使うため制約評価の外で生成
[frame_shear_ratio, Qm] = calc_frame_shear_ratio(com, ...
  rs_analysis0, cxl, cyl, Qnb, brace_in_story);

%% 許容応力度比制約
need_result = nargout == 2;
do_stress_eval = coptions.consider_stress_ratio || need_result;
% 応力制約とブレース分担率は評価しない場合の空値で初期化
beta = [];
gr = []; gs = []; cr = []; cs = []; bn = [];
if do_stress_eval
  % ブレース水平力分担率の算出（出力階解決後の [story×lc]）
  beta = calc_brace_force_share_ratio(frame_shear_ratio);

  % ブレース・柱の座屈長さ用部材長を算出
  lm_bk_x = lm;
  lm_bk_y = lm;
  lm_bk_x(mtype==PRM.BRACE) = lmem.buckling(mtype==PRM.BRACE);
  lm_bk_y(mtype==PRM.BRACE) = lmem.buckling(mtype==PRM.BRACE);
  if options.column_member_length_type == 1
    lm_bk_x(mtype==PRM.COLUMN) = calc_column_buckling_segment_length( ...
      com.nominal.column, lm(mtype==PRM.COLUMN), lr.columnx, ...
      com.member.column.idsplit);
    lm_bk_y(mtype==PRM.COLUMN) = calc_column_buckling_segment_length( ...
      com.nominal.column, lm(mtype==PRM.COLUMN), lr.columny, ...
      com.member.column.idsplit);
  end

  % 許容応力度比計算
  % 完全結果を要求する場合だけ第2出力（詳細結果）を受け取る
  stress_out = cell(1, 1+need_result);
  [stress_out{:}] = eval_nominal_allowable_stress_ratio(msdim, stn, A, ...
    Iy, Iz, msprop.Zyceff, mtype, mstype, isxdir_member, ...
    isydir_member, wgx, wgy, Em, Fm, idm2n, lb, lm, lm_bk_x, lm_bk_y, ...
    lnm, mejoint, nominal, isgmirrored, idmg2mng, idmc2mnc, options, ...
    beta, lcdir, idmc2st, com.column_bracing, Cng, Cnc, nomgc, ...
    com.column_buckling_K);
  stress_constraint = stress_out{1};
  if need_result
    stress_result = stress_out{2};
  end

  % 制約への組込みは制約オプションに従う
  if coptions.consider_stress_ratio
    gr = stress_constraint.gr + coptions.alfa_stress_ratio;
    gs = stress_constraint.gs + coptions.alfa_stress_ratio;
    cr = stress_constraint.cr + coptions.alfa_stress_ratio;
    cs = stress_constraint.cs + coptions.alfa_stress_ratio;
    bn = stress_constraint.bn + coptions.alfa_stress_ratio;
  end

  if need_result
    % 表示用ケース選択で使う梁応力比と軸力マスクだけ取り出す
    % 他の応力・座屈結果は末尾で stress_result から直接代入する
    gri = stress_result.gri;
    grj = stress_result.grj;
    grc = stress_result.grc;
    girderSectionAxialMask = stress_result.girder_axial_mask;

    % S梁断面算定表の表示用採用ケース
    tiebreak = zeros(1, size(gri, 2));
    tiebreak(PRM.LT) = eps;
    tiebreak(PRM.EXP) = eps;
    tiebreak(PRM.EYP) = eps;
    [~, girderSectionCase.ilc] = max(gri + tiebreak, [], 2);
    [~, girderSectionCase.clc] = max(grc + tiebreak, [], 2);
    [~, girderSectionCase.jlc] = max(grj + tiebreak, [], 2);

    % S梁断面算定表の軸力検定表示有無
    inm = nominal.girder.idnominal(:);
    ilc = girderSectionCase.ilc(:);
    clc = girderSectionCase.clc(:);
    jlc = girderSectionCase.jlc(:);
    sz = size(girderSectionAxialMask.i);
    has_i = girderSectionAxialMask.i(sub2ind(sz, inm, ilc));
    has_c = girderSectionAxialMask.c(sub2ind(sz, inm, clc));
    has_j = girderSectionAxialMask.j(sub2ind(sz, inm, jlc));
    girderSectionHasAxial = has_i | has_c | has_j;
  end
end
%% 層間変形角とRC基礎梁の種別推定
% LSFRの探索中は開始時の種別を使い、それ以外は対象階の倍率を求める。
do_rank_eval = coptions.consider_group_rank || need_result || nargout == 4;
ifl = [];
if do_rank_eval && ~isfield(com, 'rank_rc_girder')
  secg = com.section.girder;
  alfa = nan(numel(idfl2s), 4);
  ids = isfinite(secg.j) & secg.idfloor_factor > 0;
  ifl = unique(secg.idfloor_factor(ids));
end

% 制約を無効にした場合も、面積等価の終点には同じ最大角を使う。
if coptions.consider_inter_story || ~isempty(ifl)
  [condrift, drift_angle, drift_idcolumn, drift_dx, drift_dy, ...
    drift_height, drift_delta_x, drift_delta_y] = ...
    eval_interstory_drift(dnode, column_floor_height, ...
    lcdir, dmax, idfl2s, idmc2st, idc2n, idn2st, ...
    com.floor.standard_height, options);
end
if ~isempty(ifl)
  alfa(ifl, :) = calc_rc_girder_shear_factor(com, ifl, msprop, vix, ...
    viy, node, cxl, brace_in_story, Qm, drift_angle);
end
if coptions.consider_inter_story
  condrift = condrift+coptions.alfa_inter_story;
else
  condrift = [];
  drift_angle = [];
  drift_idcolumn = [];
  drift_dx = [];
  drift_dy = [];
  drift_height = [];
  drift_delta_x = [];
  drift_delta_y = [];
end

%% 梁中央たわみ制約（名目梁単位）
if coptions.consider_girder_deflection
  idmeg_ = nominal.girder.idmeg;
  gstype_ = com.member.girder.section_type;
  Iyd = msprop.Iy;
  Iyd(idmg2m) = Iyd(idmg2m) .* gphiI;
  [congdef, gdef_angle] = calc_nominal_girder_deflection( ...
    idmeg_, idmg2m, gstype_, lm, lf, rs, M0sw, Em, Iyd, gdmax);
  congdef = congdef + coptions.alfa_girder_deflection;
  % 断面算定省略（F）指定の梁はたわみ検定対象外（応力側と同形）
  congdef(~nominal.girder.is_allowable_stress) = -1.0;
else
  congdef = [];
  gdef_angle = [];
end

%% 幅厚比制約と部材群種別
conwtg = []; conwtc = [];
confa = []; confc = [];
% 初期点の実評価では、同じ一次応力から探索用のRC梁種別も返す。
if do_rank_eval
  if isfield(com, 'rank_rc_girder')
    rank_rc_girder = com.rank_rc_girder;
  else
    rank_rc_girder = calc_rc_girder_rank(com, rs0, alfa);
  end
end
if coptions.consider_section_wt_ratio || coptions.consider_group_rank ...
    || need_result
  % 通常評価と候補生成で実効要求と評価対象を共用する。
  [grank, crank, is_wtcon, idg, idc] = get_wtratio_requirements( ...
    com, options);
  [conwt, drank] = eval_section_wtratio(secdim, com, options, ...
    Fs, isSNsec, grank, crank, is_wtcon);
  conwtg = conwt(idg);
  conwtc = conwt(idc);
  if coptions.consider_group_rank || need_result
    % 判定ランクを代表断面から全断面へ展開し、種別別水平力を確定する
    ranksection = drank(com.section.property.idsrep);
    [confa, confc, rankmember, Qrank] = calc_group_rank(com, ...
      ranksection(idm2s), Qm, rank_rc_girder);
    if ~coptions.consider_group_rank
      confa = []; confc = [];
    end
  end
end

%% 細長比（保有耐力横補剛）制約
if coptions.consider_slenderness_ratio
  lbwfs = lb(idmwfs2m,:);
  lmwfs = lnm(idmwfs2m);
  [conslr, slratio] = calc_girder_stiffening(msdimwfs, ...
    Ag, Izg, Zyg, Zpyg, lbwfs, lmwfs, Fg, slr);
  conslr = conslr+coptions.alfa_slenderness_ratio;
else
  lbwfs = [];
  lmwfs = [];
  conslr = [];
  slratio = [];
end

%% 保有耐力接合（仕口）制約（名目梁単位）
if coptions.consider_joint_bearing_strength
  [ng_node1, ng_node2] = get_nominal_girder_end_nodes( ...
    com.member.girder, nominal.girder.idmeg);
  idm_ng = idmg2m(nominal.girder.idmeg(:, 1));
  sigu_col = calc_sigu_col(Fm(idmc2m), ...
    [nominal.girder.idmec1_lower nominal.girder.idmec1_upper], ...
    [nominal.girder.idmec2_lower nominal.girder.idmec2_upper]);
  m_num_col = calc_col_dim_jbs(com.member, secdim(idm2s(idmc2m), :), ...
    Fm(idmc2m), nominal.girder.idmec1_lower, ...
    nominal.girder.idmec2_lower);
  is_tube = is_tube_column_end(com.member, ng_node1, ng_node2);
  [conjbs, jbsratio, idjbs] = calc_joint_bearing_strength( ...
    secdim(idm2s(idm_ng), :), Zpy(idm_ng), Fm(idm_ng), ...
    msprop.steel_grade(idm_ng), sigu_col, m_num_col, is_tube, ...
    com.exclusion.is_joint_bearing_strength, options);
else
  conjbs = [];
  jbsratio = [];
  idjbs = [];
end

%% 柱梁耐力比制約
% 帳票出力用に常時計算し、制約への組込みのみオプションに従う
[concgsr, cgsr] = calc_cgstrength_ratio(Zpy, Zpz, vix, viy, ...
  idncgsr, get_cgsr_member_nodes(com.member), idmc2m, mtype, Fm, ...
  cxl, isxdir_member, isydir_member, com.cgsr.istarget);
if coptions.consider_joint_strength_ratio
  concgsr = concgsr+coptions.alfa_joint_strength_ratio;
else
  concgsr = [];
end

%% 規格サイズに関する制約
if coptions.consider_standard_section_list
  congapstd = calc_section_list_gap(secdim, secmgr);
else
  congapstd = [];
end

%% 梁せいの差制約（呼称寸法）
% 選ばれた断面の公称せいを断面リストから読み、実寸と同じ断面の組で
% 差を取る。
if coptions.consider_girder_height_gap_var
  idsec = unique(idsecHgap);
  Hnominal = zeros(size(secdim, 1), 1);
  Hnominal(idsec) = secmgr.secList.getSelectedHnominal(secdim(idsec, :));
  conhgapvar = calc_girder_height_gap_section(Hnominal, idsecHgap, ...
    options);
else
  conhgapvar = [];
end

%% 梁せいの差制約（実寸）
if coptions.consider_girder_height_gap_section
  conhgapsec = calc_girder_height_gap_section(secdim(:, 1), idsecHgap, ...
    options);
else
  conhgapsec = [];
end

%% 柱外径の差制約（呼称寸法）
if coptions.consider_column_diameter_gap
  condgapvar = calc_column_diameter_gap_var(xvar, idvarDgap, options);
else
  condgapvar = [];
end

%% 梁せい分布平滑化制約
if coptions.consider_girder_height_smooth_var
  conhsmoothvar = calc_girder_height_smooth_var(xvar, height_smooth);
else
  conhsmoothvar = [];
end

% 断面算定表の警告714と同じ座屈長さを製品の上限と比較する。
is_brb = mtype == PRM.BRACE & mstype == PRM.BRB;
conbrb = [];
if coptions.consider_brb_buckling_length && any(is_brb)
  conbrb = lmem.buckling(is_brb) ./ msprop.Lkmax(is_brb) - 1;
end

%% 制約値ベクトルの集約
cvec = [gr; gs; cr; cs; bn; congdef; conwtg; conwtc; ...
  conslr; conjbs; condrift; concgsr; congapstd; conhgapvar; ...
  conhgapsec; condgapvar; conhsmoothvar; confa; confc; conbrb]';
if nargout<2
  return
end

%% 制約メタデータ（限定結果と完全結果で共通）
result.ncon = [length(gr) length(gs) length(cr) ...
  length(cs) length(bn) length(congdef) ...
  length(conwtg) length(conwtc) length(conslr) ...
  length(conjbs) length(condrift) length(concgsr) ...
  length(congapstd) length(conhgapvar) ...
  length(conhgapsec) length(condgapvar) length(conhsmoothvar) ...
  length(confa) length(confc)];
% 分類名はprepare_lsfr_fusion_constraintsと
% check_max_section_violationが参照する。
% ラベル文字列を変更するときは両関数も更新する。
result.conlabel = {'梁曲げ応力', '梁せん断応力', '柱曲げ応力', ...
  '柱せん断応力', 'ブレース応力', '梁たわみ', '梁幅厚比', ...
  '柱幅厚比', '保有耐力横補剛', '保有耐力接合(仕口)', ...
  '層間変形', '柱梁耐力比', '断面規格', '梁せい差-呼称', ...
  '梁せい差-寸法', '柱外径', '梁せい分布', 'FA割合', 'FC割合'};

if any(is_brb)
  result.ncon(end + 1) = numel(conbrb);
  result.conlabel{end + 1} = 'BRB座屈長さ';
end

%% 出力引数に応じた結果の設定
if nargout >= 3
  restoration.slratio = slratio;
  restoration.C = C;
  restoration.vix = vix;
  restoration.viy = viy;
  restoration.lbwfs = lbwfs;
  restoration.lmwfs = lmwfs;
  restoration.lmbrb = lmem.buckling(is_brb);
  restoration.slr = slr;

  result.secdim = secdim;
  result.cxl = cxl;
  result.cyl = cyl;
  result.Qnb = Qnb;
  result.Qm = Qm;
  result.frame_shear_ratio = frame_shear_ratio;
  return
end
result.gri = gri;
result.grj = grj;
result.grc = grc;
result.cri = stress_result.cri;
result.crj = stress_result.crj;
result.gsi = stress_result.gsi;
result.gsj = stress_result.gsj;
result.csi = stress_result.csi;
result.csj = stress_result.csj;
result.bnij = stress_result.bnij;
result.form = congdef;
result.wid_thick = conwtg;
result.wid_c = conwtc;
result.fr = conslr;
result.deflect = condrift;
result.concgsr = concgsr;
result.rps = cgsr;
result.A = A;
result.Iy = Iy;
result.Iz = Iz;
result.msprop = msprop;
result.cphiI = cphiI;
result.gphiI = gphiI;
result.gphiAs = gphiAs;
result.gphiAn = gphiAn;
result.drift.angle = drift_angle;
result.drift.idcolumn = drift_idcolumn;
result.drift.dx = drift_dx;
result.drift.dy = drift_dy;
result.drift.height = drift_height;
result.drift.delta_x = drift_delta_x;
result.drift.delta_y = drift_delta_y;
result.deflection_angle = gdef_angle;
result.rank.section = ranksection;
result.rank.member = rankmember;
result.Qrank = Qrank;
result.standardGap_gc = congapstd;
result.Hgapval = conhgapvar;
result.Hgapsec = conhgapsec;
result.rs = rs;
result.rs0 = rs0;
result.rs_analysis0 = rs_analysis0;
result.beta = beta;
result.Qm = Qm;
result.Qnb = Qnb;
result.frame_shear_ratio = frame_shear_ratio;
result.Mc = Mc;
result.Mc0 = Mc0;
result.dfn = dfn;
result.dfn0 = dfn0;
result.stn = stn;
result.stcn = stcn;
result.fbny = stress_result.fbny;
result.fbnz = stress_result.fbnz;
result.fbnByFb1 = stress_result.fbn_by_fb1;
result.fcn = stress_result.fcn;
result.fcnDisplay = stress_result.fcn_display;
result.columnFcApplicable = stress_result.column_fc_applicable;
result.fsn = stress_result.fsn;
result.ftn = stress_result.ftn;
result.kcx = stress_result.kcx;
result.kcy = stress_result.kcy;
result.bkinfo = stress_result.bkinfo;
result.lbc_nominal = stress_result.lbc_nominal;
result.lbc_ltb = stress_result.lbc_ltb;
result.Cnc_ltb = stress_result.Cnc_ltb;
result.lambday = stress_result.lambday;
result.lambdaz = stress_result.lambdaz;
result.ration = stress_result.ration;
result.dvec = dvec;
result.dnode = dnode;
result.rvec = rvec;
result.rvec0 = rvec0;
result.secdim = secdim;
result.C = C;
result.vix = vix;
result.viy = viy;
result.cgsr = cgsr;
result.sw = sw;
result.ignored_moment = ignored_moment;
result.minres = recovery;
sw_f_lc = zeros(com.nnode,6,com.nlc);
sw_f_lc(:,:,1) = sw.f;
faddnode_report = com.faddnode - com.faddnode_report_excl;
result.nodal_equiv_load = com.fnode + faddnode_report ...
  - felement - sw_f_lc - ignored_moment;
result.lb = lb;
result.lf = lf;
result.lr = lr;
result.lm = lm;
% ブレース部はSS7マニュアル3.8.1の内法長さ（座屈長算定用）
result.lm_buckling = lmem.buckling;
result.lkx = stress_result.lkx;
result.lky = stress_result.lky;
result.lm_weight = lm_weight;
result.lm_nominal = lnm;
lm_bk_nom_x = lm_bk_x;
lm_bk_nom_y = lm_bk_y;
lm_bk_nom_x(mtype==PRM.COLUMN) = calc_nominal_column_length( ...
  com.nominal.column, lm_bk_x(mtype==PRM.COLUMN));
lm_bk_nom_y(mtype==PRM.COLUMN) = calc_nominal_column_length( ...
  com.nominal.column, lm_bk_y(mtype==PRM.COLUMN));
result.lm_bk_nominal = lm_bk_nom_x;
result.lm_bk_nominal_x = lm_bk_nom_x;
result.lm_bk_nominal_y = lm_bk_nom_y;
result.cbs = cbs;
result.joint_stiff = joint_stiff;
result.baseline = baseline;
result.node = node;
result.floor = floor;
result.story = story;
result.slratio = slratio;
result.conslr = conslr;
result.jbsratio = jbsratio;
result.idjbs = idjbs;
result.cxl = cxl;
result.cyl = cyl;
result.felement = felement;
% 全荷重と自重が確定したここで節点重量を一度だけ求める
result.nodal_weight = calc_nodal_weight(com, sw, cxl, cyl, lm, idm2n);
result.state = state;
result.id_center_sel = stress_result.id_center_sel;
result.girderSectionCase = girderSectionCase;
result.girderSectionAxialMask = girderSectionAxialMask;
result.girderSectionHasAxial = girderSectionHasAxial;
result.nomgc = stress_result.nomgc;

return
end
