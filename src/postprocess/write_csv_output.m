function [result, com] = write_csv_output(xvar, com, options, secdim)
%write_csv_output - 計算結果をCSVファイルに出力する
%
%   [result, com] = write_csv_output(xvar, com, options, secdim) は、
%   解析・断面算定の結果を Shift_JIS の CSV ファイルに
%   書き出す。出力先は options.outputfile で指定する。
%
%   入力引数:
%     xvar    - 設計変数ベクトル
%     com     - 共通オブジェクト
%     options - オプション構造体
%     secdim  - 選定済みの断面寸法と製品行（省略時・空は出力時に選定）
%
%   出力引数:
%     result  - 解析結果構造体
%     com     - 出力断面の座標と部材対応を持つ共通データ

% 「仮定」の断面は、入力の仮定断面から求めた設計変数で選ぶ。
secmgr = com.secmgr;
secdim0 = secmgr.findNearestSection(com.design.variable.value, options);
secdim0 = apply_initial_brb_sections(secdim0, com, options);
% 保存解を指定しないCHECKで、評価する設計変数が入力の仮定断面から
% 求めた値と同じ場合は、指定製品を含む仮定断面をそのまま評価する。
if nargin < 4 || isempty(secdim)
  if strcmp(options.exemode, 'CHECK') && isempty(options.solutionfile) ...
      && isequal(xvar(:), com.design.variable.value(:))
    secdim = secdim0;
  else
    secdim = secmgr.findNearestSection(xvar, options);
  end
end
com = update_frame_data(secdim, com, options);

%% 計算の準備
nlc = com.nlc;
loadcase = com.loadcase;
output = options.outputfile;

% 断面関連
secb = com.section.brace;
stype = com.section.property.type;

%% 解析
[cvec, result] = analysis_constraint(xvar, secdim, com, options);

% resultへ保持した解析診断の警告をここで一度だけ発行する
warn_result_diagnostics(com, result);

% 最適解
secdim = result.secdim;
[fval, fdetail, cost] = objective_lsr(secdim, secmgr, com.steel_cost, ...
  com.section);

[fout, msg] = fopen(output, 'w+', 'native', 'Shift_JIS');
if fout == -1
  error('write_csv_output:FileOpenError', ...
    ['出力ファイルを開けませんでした。' ...
    '\n詳細: %s\nパス: %s\nExcel等でファイルを' ...
    '開いている場合は閉じてください。'], msg, output);
end

%% 一般
fprintf(fout, 'ApName,YLAB\n');
fprintf(fout, 'Version,%s\n', options.version);
fprintf(fout, 'ExeMode,%s\n', options.exemode);
fprintf(fout, 'Algorithm,%s\n', options.algorithm);
fprintf(fout, '計算日,%s\n', datetime('today'));

%% 最適化問題
write_csv_optimization_problem(com, result, options, fval, cvec, fout);

%% 設計変数
fprintf(fout, '\n\nname=設計変数,\n');
if any(secmgr.idsec2stype == PRM.BRB)
  fprintf(fout, '%s\n', PRM.BRB_SOLUTION_FORMAT);
end
fprintf(fout, '%g,%g,%g,%g,%g,%g,%g,%g,%g,%g,\n', xvar);
if mod(numel(xvar), 10) ~= 0
  fprintf(fout, '\n');
end

%% 設計変数
fprintf(fout, '\n\nname=設計変数(初期解),\n');
if any(secmgr.idsec2stype == PRM.BRB)
  fprintf(fout, '%s\n', PRM.BRB_SOLUTION_FORMAT);
end
fprintf(fout, '%g,%g,%g,%g,%g,%g,%g,%g,%g,%g,\n', options.x0);
if mod(numel(options.x0), 10) ~= 0
  fprintf(fout, '\n');
end

%% 制約違反量
write_csv_constraint_problem(result, options, cvec, fout);

%% 目的関数
fprintf(fout, '\n\nname=鋼材量,\n');
fprintf(fout, '種類,重量(ton),コスト\n');
fprintf(fout, 'S柱梁,%.2f,%.2f\n', fdetail.weight, fdetail.cost);
fprintf(fout, 'S梁,%.2f,%.2f\n', fdetail.weight_girder, ...
  fdetail.cost_girder);
fprintf(fout, 'S柱,%.2f,%.2f\n', fdetail.weight_column, ...
  fdetail.cost_column);
fprintf(fout, '断面リスト番号,重量(ton),コスト\n');
for id=1:secmgr.getNumSectionSubList
  weight_sublist = fdetail.weight_sublist(id);
  cost_sublist = fdetail.cost_sublist(id);
  fprintf(fout, '%d,%.2f,%.2f\n', id, weight_sublist, cost_sublist);
end

%% 構造階高
[fhhead, fhbody] = write_cell_floor_height(com, result);
write_table(fout, '構造階高', fhhead, fhbody, true);

%% 節点座標
[nchead, ncbody] = write_cell_node_coordinate(result);
write_table(fout, '節点座標(構造心)', nchead, ncbody, true);

%% 柱梁断面リスト
[gshead, gsbody, cshead, csbody] = write_cell_section_list(...
  secdim, com, options);
write_table(fout, '柱断面リスト', cshead, csbody, true);
write_table(fout, '梁断面リスト', gshead, gsbody, true);

%% 柱梁断面リスト(SS7用)
[gshead, gsbody, cshead, csbody, cbshead, cbsbody] = ...
  write_cell_section_list_ss7(secdim, com, result.cbs, options);

%% ブレース断面リストの出力
[bshead, bsbody] = write_cell_brace_manufacturer_section_list_ss7(...
  secb, stype, secdim, com.secmgr);
[blhead, blbody] = write_cell_brace_section_list_ss7(...
  secb, stype, secdim, com.secmgr, com.material);

write_table(fout, 'S柱断面', cshead, csbody, true);
write_table(fout, 'メーカー製柱脚断面', cbshead, cbsbody, true);
write_table(fout, 'S梁断面', gshead, gsbody, true);
write_table(fout, '鉛直ブレース断面リスト', blhead, blbody, true);
write_table(fout, '鉛直ブレース断面リスト(メーカー製品)', ...
  bshead, bsbody, true);

%% 仮定断面出力
% 選定後の柱脚ではなく、仮定の柱径に対応する柱脚を選ぶ。
cbs = calc_column_base_section(secdim0, com.section, com.column_base_list);
[gshead, gsbody, cshead, csbody, cbshead, cbsbody] = ...
  write_cell_section_list_ss7(secdim0, com, cbs, options);

% ブレース断面リストの出力（仮定）
[slhead, slbody] = write_cell_brace_steel_section_list(...
  secb, stype, secdim0, com.secmgr, com.material);
[tbhead, tbbody] = write_cell_brace_tb_section_list(...
  secb, stype, secdim0, com.secmgr);
[bshead, bsbody] = write_cell_brace_manufacturer_section_list(...
  secb, stype, secdim0, com.secmgr);
if strcmp(options.exemode, 'CHECK') && ~isempty(options.solutionfile) ...
    && ~isempty(bsbody)
  % 保存解の検定に使わない製品も、入力時に照合した品番で示す。
  initial = com.section.initial.brace;
  [found, rows] = ismember(initial.name, bsbody(:, 1));
  bsbody(rows(found), 3) = initial.dimension(found);
end

write_table(fout, 'S柱断面(仮定)', cshead, csbody, true);
write_table(fout, 'メーカー製柱脚断面(仮定)', cbshead, cbsbody, true);
write_table(fout, 'S梁断面(仮定)', gshead, gsbody, true);
write_table(fout, '鉛直ブレース断面(鋼材)(仮定)', slhead, slbody, true);
write_table(fout, '鉛直ブレース断面(引張ブレース)(仮定)', ...
  tbhead, tbbody, true);
write_table(fout, '鉛直ブレース断面(メーカー製品)(仮定)', ...
  bshead, bsbody, true);

%% 断面剛性表
[gphead, gpbody] = write_cell_girder_property(com, result);
[bphead, bpbody] = write_cell_brace_property(com, result);
write_table(fout, '梁剛性表,case=標準', gphead, gpbody);

[cphead, cpbody] = write_cell_column_property(com, result);
write_table(fout, '柱剛性表,case=標準', cphead, cpbody);
write_table(fout, '鉛直ブレース剛性表,case=標準', bphead, bpbody, true);

%% 柱座屈長さ
[cblhead, cblbody] = write_cell_column_buckling_length(com, result);
write_table(fout, '柱座屈長さ,case=標準', cblhead, cblbody, true);

%% 柱座屈長さ係数の自動計算
if ~isempty(result.bkinfo) ...
    && options.consider_column_buckling_length_factor
  [bkh, bkb] = write_cell_column_buckling_length_factor(com, result);
  write_table(fout, '柱座屈長さ係数の自動計算,case=標準', bkh, bkb, true);
end

%% 水平力分担表
for ilc = [PRM.EXP PRM.EXN PRM.EYP PRM.EYN]
  [fsrh, fsrb] = write_cell_force_share_ratio(com, result, ilc);
  write_table(fout, sprintf('水平力分担表,case=%s', ...
    loadcase.name{ilc}), fsrh, fsrb);
end

%% 保有耐力横補剛
stgcell = write_cell_girder_stiffening(com, result);
write_table(fout, '保有耐力横補剛', stgcell.head, stgcell.body, true);

%% 節点重量表
[nwhead, nwbody] = write_cell_nodal_weight(com, result);
write_table(fout, '節点重量表(固定+積載)', nwhead, nwbody);
if any(com.force.element.wusage == PRM.WUSAGE_SEISMIC) ...
    || any(com.force.nodal.wusage == PRM.WUSAGE_SEISMIC)
  [nshead, nsbody] = write_cell_nodal_weight_seismic(com, result);
  write_table(fout, '節点重量表(地震時)', nshead, nsbody, true);
  [swhead, swbody] = write_cell_seismic_weight(com, result);
  write_table(fout, '地震用重量', swhead, swbody);
end

%% 等価節点荷重
[nlhead, nlbody] = write_cell_nodal_equiv_load(com, result, false);
write_table(fout, '等価節点荷重,case=G+P', nlhead, nlbody, true);

%% 変位量（重心位置）
for icase = 1:nlc
  [cdhead, cdbody] = write_cell_center_displacement(com, result, icase);
  write_table(fout, sprintf('変位量(重心位置)(一次),case=%s', ...
    loadcase.name{icase}), cdhead, cdbody, true);
end

%% 変位量（節点）
for icase = 1:nlc
  [ndhead, ndbody] = write_cell_nodal_displacement(com, result, icase);
  write_table(fout, sprintf('変位量(節点)(一次),case=%s', ...
    loadcase.name{icase}), ndhead, ndbody, true);
end

%% 梁応力表
for icase = 1:nlc
  [gflhead, gflbody] = write_cell_girder_force_list(com, result, icase);
  write_table(fout, sprintf('梁応力表(一次),case=%s', ...
    loadcase.name{icase}), gflhead, gflbody, true);
end

%% 柱応力表
for icase = 1:nlc
  [cflhead, cflbody] = write_cell_column_force_list(com, result, icase);
  write_table(fout, sprintf('柱応力表(一次),case=%s', ...
    loadcase.name{icase}), cflhead, cflbody, true);
end

%% 鉛直ブレース応力表
for icase = 1:nlc
  [bflhead, bflbody] = write_cell_brace_force_list(com, result, icase);
  write_table(fout, sprintf('鉛直ブレース応力表(一次),case=%s', ...
    loadcase.name{icase}), bflhead, bflbody, true);
end

%% 任意配置鉛直ブレース応力表
for icase = 1:nlc
  [head, body] = write_cell_arbitrary_brace_force_list(com, result, icase);
  write_table(fout, sprintf('任意配置鉛直ブレース応力表(一次),case=%s', ...
    loadcase.name{icase}), head, body, true);
end

%% 水平ブレース応力表
for icase = 1:nlc
  [hbflhead, hbflbody] = write_cell_horizontal_brace_force_list(...
    com, result, icase);
  write_table(fout, sprintf('水平ブレース応力表(一次),case=%s', ...
    loadcase.name{icase}), hbflhead, hbflbody, true);
end

%% 支点応力表
for icase = 1:nlc
  [rflhead, rflbody] = write_cell_reaction_force_list(com, result, icase);
  write_table(fout, sprintf('支点応力表(一次),case=%s', ...
    loadcase.name{icase}), rflhead, rflbody, true);
end

%% 梁設計応力表
for icase = 1:2
  [dgflhead, dgflbody] = write_cell_design_girder_force_list(...
    com, result, icase);
  switch icase
    case 1
      label = '長期';
    case 2
      label = '地震時';
  end
  write_table(fout, sprintf('梁設計応力表,case=%s', ...
    label), dgflhead, dgflbody);
end

%% 柱設計応力表
for icase = 1:2
  [dcflhead, dcflbody] = write_cell_design_column_force_list(...
    com, result, icase);
  switch icase
    case 1
      label = '長期';
    case 2
      label = '地震時';
  end
  write_table(fout, sprintf('柱設計応力表,case=%s', ...
    label), dcflhead, dcflbody);
end

%% ブレース応力表
for icase = 1:2
  [dbflhead, dbflbody] = write_cell_design_brace_force_list(...
    com, result, icase);
  switch icase
    case 1
      label = '長期';
    case 2
      label = '地震時';
  end
  write_table(fout, sprintf('鉛直ブレース設計応力表,case=%s', ...
    label), dbflhead, dbflbody);
end

%% 鉛直ブレース設計応力表(組合せ前)
[dbiflhead, dbiflbody] = write_cell_design_brace_init_force_list(...
  com, result);
write_table(fout, '鉛直ブレース設計応力表(組合せ前)', ...
  dbiflhead, dbiflbody);

%% 梁設計応力表(組合せ前)
[dgiflhead, dgiflbody] = write_cell_design_girder_init_force_list(...
  com, result);
write_table(fout, '梁設計応力表(組合せ前)', dgiflhead, dgiflbody);

%% 柱設計応力表(組合せ前)
[dciflhead, dciflbody] = write_cell_design_column_init_force_list(...
  com, result);
write_table(fout, '柱設計応力表(組合せ前)', dciflhead, dciflbody);

%% S梁検定比一覧
[asrghead, asrgbody] = write_cell_allowable_stress_ratio_girder(...
  com, result);
write_table(fout, 'S梁検定比一覧', asrghead, asrgbody, true);

for ilc = [PRM.LT PRM.EXP PRM.EXN PRM.EYP PRM.EYN]
  [asrgbh, asrgbb] = ...
    write_cell_allowable_stress_ratio_girder_by_case(com, result, ilc);
  write_table(fout, sprintf('S梁検定比一覧(ケース・部材ごと),case=%s', ...
    PRM.load_case_combo_name(ilc)), asrgbh, asrgbb, true);
end

%% S柱検定比一覧
[asrchead, asrcbody] = write_cell_allowable_stress_ratio_column(...
  com, result);
write_table(fout, 'S柱検定比一覧', asrchead, asrcbody, true);

for ilc = [PRM.LT PRM.EXP PRM.EXN PRM.EYP PRM.EYN]
  [asrcbh, asrcbb] = ...
    write_cell_allowable_stress_ratio_column_by_case(com, result, ilc);
  write_table(fout, sprintf('S柱検定比一覧(ケース・部材ごと),case=%s', ...
    PRM.load_case_combo_name(ilc)), asrcbh, asrcbb, true);
end

%% 鉛直ブレース検定比一覧
[asrbhead, asrbbody] = write_cell_allowable_stress_ratio_brace(...
  com, result);
if ~isempty(asrbbody)
  % 見出し1行目の「N」は左下りと右下りで共有する。
  fprintf(fout, '\n\nname=鉛直ブレース検定比一覧\n');
  write_csv_from_cell(fout, {'符号','N'}, [], false);
  write_csv_from_cell(fout, asrbhead, asrbbody, true, true);
end

%% S梁断面算定表
scgbody = write_cell_section_calculation_girder(com, result, options);
write_table(fout, 'S梁断面算定表', [], scgbody);

%% S柱断面算定表
sccbody = write_cell_section_calculation_column(com, result, options);
write_table(fout, 'S柱断面算定表', [], sccbody);

%% 鉛直ブレース断面算定表
scbbody = write_cell_section_calculation_brace(com, result);
write_table(fout, '鉛直ブレース断面算定表', [], scbbody);

%% 層間変形角
for icase = [PRM.EXP PRM.EXN PRM.EYP PRM.EYN]
  [sdrhead, sdrbody] = write_cell_interstory_drift(com, ...
    result, options, icase);
  write_table(fout, sprintf('層間変形角,case=%s', ...
    loadcase.name{icase}), sdrhead, sdrbody, true);
end

%% 柱梁耐力比
% SS7と同様に対象接合部があれば常時出力する（オプションは制約のみ）
for icase = [PRM.EXP PRM.EXN PRM.EYP PRM.EYN]
  if com.ncgsr==0
    break
  end
  cgscell = write_cell_column_gider_strength(com, result, icase);
  write_table(fout, sprintf('柱梁耐力比,case=%s', ...
    loadcase.name{icase}), cgscell.head, cgscell.body, true);
end

%% 柱・梁群の種別
for ilc = [PRM.EXP PRM.EXN PRM.EYP PRM.EYN]
  [head, body] = write_cell_column_girder_group_rank(com, result, ilc);
  switch ilc
    case PRM.EXP, label = 'X正加力';
    case PRM.EXN, label = 'X負加力';
    case PRM.EYP, label = 'Y正加力';
    case PRM.EYN, label = 'Y負加力';
  end
  write_table(fout, sprintf('柱・梁群の種別,case=%s', label), ...
    head, body, true);
end

%% 鉄骨数量
[sch, scb] = write_cell_steel_cost_column(com, result, cost);
write_table(fout, '柱の部位ごと数量(鉄骨)', sch, scb);
[sgh, sgb] = write_cell_steel_cost_girder(com, result, cost);
write_table(fout, '大梁の部位ごと数量(鉄骨)', sgh, sgb, true);
[sbh, sbb] = write_cell_steel_cost_brace(com, result, cost);
write_table(fout, '鉛直ブレースの部位ごと数量(鉄骨)', sbh, sbb, true);
[shh, shb] = write_cell_steel_cost_hbrace(com, result, cost);
write_table(fout, '水平ブレースの部位ごと数量(鉄骨)', shh, shb, true);

%% 部位別集計表(鉄骨)
[smh, smb] = write_cell_steel_cost_summary(com, options, cost, secdim);
write_table(fout, '部位別集計表(鉄骨)', smh, smb);

fclose(fout);
fclose('all');

return
end

function write_table(fout, name, head, body, auto_marker)
%write_table - テーブル出力（body空なら全体をスキップ）
%
%   write_table(fout, name, head, body, auto_marker) は、
%   body が空でない場合のみテーブルを出力する。auto_marker=true のとき
%   は各物理行=1論理行（A パターン）として行末に <RE> を自動付与する。
%
%   入力引数:
%     fout        - ファイル識別子
%     name        - テーブル名（name= に続く文字列）
%     head        - ヘッダ部セル配列（空可）
%     body        - データ部セル配列
%     auto_marker - 自動 marker 付与フラグ (省略時false。
%                   true=Aパターン、false=① 明示管理 / B パターン)
%
%   出力引数:
%     なし
if nargin < 5, auto_marker = false; end
if size(body, 1) == 0
  return
end
% 末尾の空行を除去
while size(body, 1) > 0 && all(cellfun(@isempty, body(end, :)))
  body(end, :) = [];
end
if size(body, 1) == 0
  return
end
fprintf(fout, '\n\n');
fprintf(fout, 'name=%s\n', name);
write_csv_from_cell(fout, head, body, true, auto_marker);

return
end
