function scgbody = write_cell_section_calculation_girder( ...
  com, result, options)
%write_cell_section_calculation_girder - S梁断面算定表セル配列を生成
%
%   scgbody = write_cell_section_calculation_girder(com, result, options)
%   は、各層の名目梁に対して断面諸量・応力・検定比をまとめた
%   断面算定表のボディ行を出力用セル配列として返す。
%   options.section_calc_all_members=false のときは符号ごとに
%   最大検定比を持つ代表部材のみを出力する。
%   梁全体の最大検定比が長期・配置方向加力時より直交加力時に
%   大きい場合は、直交加力時の応力と検定比を併記する。
%
%   入力引数:
%     com     - 共通オブジェクト
%     result  - 解析結果構造体 (secdim, ration, fbny, fcn, nomgc 等)
%     options - 出力オプション構造体
%               section_calc_all_members, consider_web_at_girder_center,
%               consider_web_at_girder_end, output_girder_list_label
%
%   出力引数:
%     scgbody - 断面算定表のボディ行セル配列 [nrow×16]
%               （15列のデータ + 末尾1列の連結マーカー列）
%
%   備考:
%     - 中央位置は result.nomgc.xc_design(ing) を参照する。
%     - C 補正係数はfbがfb1式で決定したときのみ表示する。

% 定数
nng = com.num.nominal_girder;
nlc = com.nlc;
nstory = com.nstory;
mb = 28;  % 直交加力時の8行と警告・注意4行を含む最大行数
ncol = 16;
gdmax = 300;

% 共通配列
girder = com.member.girder;
nominal_girder = com.nominal.girder;
secg = com.section.girder;
secmgr = com.secmgr;
secdim = result.secdim;
lm_nominal = result.lm_nominal;
lfg = result.lf.girder;
lb = com.nominal.girder.stiffening_lb;
lbn_nom = result.nomgc.lb;
id_center_sel = result.id_center_sel;
dfn = result.dfn;
fbny = result.fbny;
fbn_by_fb1 = result.fbnByFb1;
fcn = result.fcn;
stn = result.stn;

C = result.C;
girder_axial_mask = result.girderSectionAxialMask;
if options.consider_web_at_girder_center
  Zc = result.msprop.Zy;
else
  Zc = result.msprop.Zyf;
end
if options.consider_web_at_girder_end
  Zij = result.msprop.Zysc;
else
  Zij = result.msprop.Zyf;
end
A = result.msprop.A;
Asc = result.msprop.Asc;
Aw = result.msprop.Aw;
F = result.msprop.F;
material_name = result.msprop.material_name;
slratio = result.slratio;
has_slr = isstruct(slratio);
dangle = result.deflection_angle;
if isempty(dangle)
  dangle = zeros(nng, 1);  % 梁たわみ検討オフ時
end
ration = abs(result.ration);
gri_all = result.gri;
grj_all = result.grj;
grc_all = result.grc;
gsi_all = result.gsi;
gsj_all = result.gsj;
idsecg2sec = com.section.girder.idsec;
stype = com.section.property.type;

if isempty(ration)
  scgbody = cell(0, ncol);
  return
end

% 梁許容応力度比
gri = reshape(gri_all, [], nlc) + 1;
grj = reshape(grj_all, [], nlc) + 1;
grc = reshape(grc_all, [], nlc) + 1;
gsi = reshape(gsi_all, [], nlc) + 1;
gsj = reshape(gsj_all, [], nlc) + 1;

% 代表部材の選定と直交加力時の出力には丸め前の検定比を使う。
ratio_ = max(max(gri, grc), grj);
max_ratio_all = max(ratio_, [], 2);
lcdir = com.loadcase.dir(:)';
ilc_x = lcdir == PRM.EXP | lcdir == PRM.EXN;
ilc_y = lcdir == PRM.EYP | lcdir == PRM.EYN;
% 同値の場合は長期と正加力を優先する。方向間の比較には使わない。
tiebreak = zeros(1, nlc);
tiebreak(ismember(lcdir, [PRM.LT PRM.EXP PRM.EYP])) = eps;

% ID変換
idmeg1_ = nominal_girder.idmeg(:,1);
idnm2stype = girder.section_type(idmeg1_);
idnm2sg = girder.idsecg(idmeg1_);
idnm2dir = girder.idir(idmeg1_, 1);
idnm2story = girder.idstory(idmeg1_, 1);
idnm2x = girder.idx(idmeg1_, 1);
idnm2y = girder.idy(idmeg1_, 1);
idnm2z = girder.idz(idmeg1_, 1);
idnm2mg = nominal_girder.idmeg;
idnmg2nm = nominal_girder.idnominal;
idmg2m = girder.idme;

% 出力順序マッピング（出力制御の符号順）
ogl_ = options.output_girder_list_label;
secg_order = zeros(nng, 1);
if ~isempty(ogl_)
  for ing_ = 1:nng
    name_ = secg.name{idnm2sg(ing_)};
    pos_ = find(matches(ogl_, name_), 1);
    if ~isempty(pos_)
      secg_order(ing_) = pos_;
    else
      secg_order(ing_) = numel(ogl_) + idnm2sg(ing_);
    end
  end
else
  secg_order(:) = idnm2sg;
end

% SS7表示順の座標キー
report_frame_order = idnm2y;
report_coord_order = idnm2x;
is_y_girder = idnm2dir == PRM.Y;
report_frame_order(is_y_girder) = idnm2x(is_y_girder);
report_coord_order(is_y_girder) = idnm2y(is_y_girder);

% --- S梁断面算定表 ---
scgbody = cell(mb * nng, ncol);
iggg = 1:nng;
irow = 0;
for i = 1:nstory
  ist = nstory - i + 1;
  prev_mat_key = '';
  mask_ = idnm2story == ist & idnm2stype == PRM.WFS ...
    & nominal_girder.is_allowable_stress;
  cands_ = iggg(mask_);
  % 符号順は方向横断で優先し、同一符号内は方向順で並べる。
  sort_key_ = [secg_order(cands_), idnm2dir(cands_), ...
    report_frame_order(cands_), report_coord_order(cands_), ...
    idnm2z(cands_)];
  [~, ord_] = sortrows(sort_key_);
  cands_ = cands_(ord_);
  if ~options.section_calc_all_members
    cands_ = pick_representative(cands_);
  end
  for k_ = 1:length(cands_)
      ing = cands_(k_);
      inm = idnmg2nm(ing);

      isg = idnm2sg(ing);

      % 箇所ごとの部材番号
      idsub = nominal_girder.idsub(ing, :);
      idsub_nomgc = result.nomgc.idsub(ing, :);
      ig1 = idnm2mg(ing, idsub(1));
      im1 = idmg2m(ig1);
      ig2 = idnm2mg(ing, idsub(2));
      im2 = idmg2m(ig2);

      iwfs1 = [];
      if has_slr
        iwfs1 = get_stiffening_iwfs(girder, nonzeros(idnm2mg(ing,:)));
      end
      has_slr_report_ = ~isempty(iwfs1);

      % 梁エントリの開始行を記録（最終行以外は CONT_MARKER で連結し、
      % SS7 と同じ単一論理行ブロックとして cmp7 で照合できるようにする）
      irow_block_start = irow + 1;

      % --- 鉄骨ヘッダ行（材料名とF値は代表部材の材料） ---
      is_ = idsecg2sec(isg);
      mat_ = material_name{im1};
      F_ = F(im1);
      hkey_ = sprintf('%s_%.0f', mat_, F_);
      if ~strcmp(hkey_, prev_mat_key)
        irow = irow + 1;
        fmt_ = ['鉄骨： 左端  [ %-9s] Ｆ値 %.1f  中央' ...
          '  [ %-9s] Ｆ値 %.1f  右端  [ %-9s] Ｆ値 %.1f'];
        scgbody{irow,1} = sprintf(fmt_, mat_, F_, mat_, F_, mat_, F_);
        irow = irow + 1; % 空行
        prev_mat_key = hkey_;
      end

      % --- 符号行 ---
      lm_ = lm_nominal(im1);
      [ns_, lb_report_] = get_stiffening_lb_report( ...
        nominal_girder, ing, lm_);
      % 内法スパン (柱面間)。dangle は内法基準で計算されているため
      % たわみδの絶対値も内法スパンを掛けて算出する（SS7仕様）
      lgn_ = lm_ - lfg(ig1, 1) - lfg(ig2, 2);
      da_ = dangle(ing);
      delta_ = abs(da_) * lgn_;
      if da_ ~= 0
        dL_ = min(round(1/abs(da_)), 99999);
      else
        dL_ = 99999;
      end
      is_deflection_ng_ = abs(da_) * gdmax > 1.0;
      if is_deflection_ng_
        deflection_suffix_ = '*';
      else
        deflection_suffix_ = '';
      end
      irow = irow + 1;
      scgbody{irow,1} = sprintf('[ %s ]', secg.full_name{isg});
      scgbody{irow,2} = sprintf('[%s', girder.story_name{ig1});
      scgbody{irow,3} = girder.frame_name{ig1};
      scgbody{irow,4} = girder.coord_name{ig1, 1};
      scgbody{irow,5} = '-';
      scgbody{irow,6} = sprintf('%s]', girder.coord_name{ig2, 2});
      scgbody{irow,7} = sprintf('部材長 %.0f', lm_);
      scgbody{irow,9} = sprintf('たわみδ %s δ/L 1/%.0f%s', ...
        fmt_ceil_abs(delta_, 3), dL_, deflection_suffix_);
      scgbody{irow,13} = sprintf('補剛数 %d', ns_);
      if ns_ > 0 && has_slr_report_
        maxLb_ = slratio.lbmax(iwfs1);
        scgbody{irow,15} = sprintf('最大Lb %.0f', maxLb_);
      end

      % --- 断面行 ---
      idsl_ = secdim(is_, PRM.MAPPED_SECDIM_SLIST);
      idsection_ = secdim(is_, PRM.MAPPED_SECDIM_SECTION);
      sl_ = secmgr.secList.list{idsl_};
      sym_ = sl_.symbol{idsection_};
      stype_ = stype(is_);
      dim_ = secdim(is_, :);
      secname_ = format_steel_cost_dim(stype_, dim_, sym_);
      is_r = idsecg2sec(isg);
      rk_v = result.rank.section(is_r);
      if rk_v ~= PRM.RANK_NONE
        rk_s = PRM.MEMBER_RANK_NAME{rk_v};
      else
        rk_s = '';
      end
      irow = irow + 1;
      scgbody{irow,1} = sprintf('%s [%s]', secname_, rk_s);
      is_ok_equal_ = true;
      is_ok_end_ = true;
      is_ok_slr_ = true;
      if ns_ > 0 && has_slr_report_
        scgbody{irow, 7} = 'Lb1';
        scgbody{irow, 8} = 'Lb2';
        scgbody{irow, 9} = 'Lb3';
        scgbody{irow,10} = 'Lb4';
      end
      if has_slr_report_
        % 片端ピンでも欄名は残し、均等間隔の数値だけを空欄とする。
        scgbody{irow,11} = '均等';
        is_ok_equal_ = slratio.isOkEqual(iwfs1);
        is_ok_end_ = slratio.isOkEnd(iwfs1);
        is_ok_slr_ = slratio.isOk(iwfs1);
        % 均等間隔の検定は名目梁の両外端が検定対象の梁だけで行う。
        if girder.slr_is_target(ig1, 1) && girder.slr_is_target(ig2, 2)
          nreq_ = abs(slratio.nreq(iwfs1));
          lam_ = slratio.lambda(iwfs1);
          % 等間隔配置の限界Lbを最大Lbが超える場合は補剛不能を示す *
          if ~is_ok_equal_
            scgbody{irow,12} = sprintf('必要補剛数(等) %.0f本*', nreq_);
          else
            scgbody{irow,12} = sprintf('必要補剛数(等) %.0f本', nreq_);
          end
          scgbody{irow,15} = sprintf('λ %d', ceil(lam_));
        end
      end

      nl_ = 0;
      nr_ = 0;
      lbreq2_str_ = '';
      lbreq2_suffix_ = '';
      if has_slr_report_ && ~is_ok_equal_
        lbreq2_ = slratio.lbreq2(iwfs1);
        % 端部本数: Myを超える範囲を端部限界Lb間隔で配置する
        if lbreq2_ > 0
          nl_ = ceil(slratio.lbmy(iwfs1, 1) / lbreq2_);
          nr_ = ceil(slratio.lbmy(iwfs1, 2) / lbreq2_);
        end
        lbreq2_str_ = fmt_ceil_abs(lbreq2_, 0);
        if ~is_ok_end_
          lbreq2_suffix_ = '*';
        end
      end
      combine_end_row_ = has_slr_report_ && ~is_ok_equal_ && ns_ > 0;

      % --- 端部行（端部に設ける補剛本数 + 限界Lb） ---
      % 補剛数がある場合はSS7と同じくLb値行に端部情報を併記する。
      if has_slr_report_ && ~is_ok_equal_ && ~combine_end_row_
        irow = irow + 1;
        scgbody{irow,11} = '端部';
        scgbody{irow,12} = sprintf('(左) %d本 (右) %d本', nl_, nr_);
        scgbody{irow,15} = ['限界Lb ' lbreq2_str_ lbreq2_suffix_];
      end

      % --- Lb値行（補剛数>0のとき） ---
      if ns_ > 0 && has_slr_report_
        irow = irow + 1;
        % 補剛数2では中央の1区間をLb2だけに表示する。
        scgbody{irow, 7} = sprintf('%.0f', lb_report_(1));
        scgbody{irow,10} = sprintf('%.0f', lb_report_(4));
        if ns_ >= 2
          scgbody{irow,8} = sprintf('%.0f', lb_report_(2));
        end
        if ns_ >= 3
          scgbody{irow,9} = sprintf('%.0f', lb_report_(3));
        end
        if combine_end_row_
          scgbody{irow,11} = '端部';
          scgbody{irow,12} = sprintf('(左) %d本 (右) %d本', nl_, nr_);
          scgbody{irow,15} = ['限界Lb ' lbreq2_str_ lbreq2_suffix_];
        end
      end

      % 長期を含む配置方向の欄を先に出力する。
      if is_y_girder(ing)
        lc1 = find(lcdir == PRM.LT | ilc_y);
        lc2 = find(ilc_x);
      else
        lc1 = find(lcdir == PRM.LT | ilc_x);
        lc2 = find(ilc_y);
      end
      warn_shear = false;
      add_rows(lc1, '');
      if max(ratio_(ing, lc2)) > max(ratio_(ing, lc1))
        add_rows(lc2, '<直交加力時>');
      end

      % --- 警告・注意行（SS7互換） ---
      if max_ratio_all(ing) > 1.0
        irow = irow + 1;
        scgbody{irow, 1} = ['警告  672： S梁で曲げ応力度が' ...
          '許容曲げ応力度を超えています。'];
      end
      if warn_shear
        irow = irow + 1;
        scgbody{irow, 1} = ['警告  673： S梁でせん断応力度が' ...
          '許容せん断応力度を超えています。'];
      end
      if is_deflection_ng_
        irow = irow + 1;
        scgbody{irow, 1} = ['注意  675： S梁でたわみが鋼構造設計規準の' ...
          '制限値(1/300)を超えています。'];
      end
      if ~is_ok_slr_
        irow = irow + 1;
        scgbody{irow, 1} = ['注意  676： S梁で横補剛が基準解説書の' ...
          '制限値を満たしていません。'];
      end

      % この梁エントリの最終行以外を CONT_MARKER 連結
      for r_ = irow_block_start:irow-1
        scgbody{r_, ncol} = PRM.CONT_MARKER;
      end
  end
end
scgbody = scgbody(1:irow, :);

return

  function add_rows(idlc, label)
  %add_rows - S梁断面算定表に指定方向の応力と検定比を追加する
  %
  %   add_rows(idlc, label) は、左端・中央・右端でそれぞれ
  %   検定比が最大となるケースを選び、同じケースの値を出力する。
  %
  %   入力引数:
  %     idlc  - 比較する荷重ケース番号
  %     label - 配置方向は空文字、直交方向は「<直交加力時>」
  %
  %   出力引数:
  %     なし（scgbody と irow を更新する）
    ilc = pick_max_case(gri_all, idlc);
    clc = pick_max_case(grc_all, idlc);
    jlc = pick_max_case(grj_all, idlc);
    sel_center = id_center_sel(ing, clc);
    igc = idnm2mg(ing, idsub_nomgc(sel_center));
    has_axial = girder_axial_mask.i(inm, ilc) || ...
      girder_axial_mask.c(inm, clc) || girder_axial_mask.j(inm, jlc);
    warn_shear = warn_shear || gsi(ing, ilc) > 1 || gsj(ing, jlc) > 1;

    % --- ヘッダ行 ---
    irow = irow + 1;
    scgbody(irow, :) = {label, '左端', 'JOINT', '中央', ...
      'JOINT', '右端', '左/-仕口-/右', '', '', '左端', ...
      'JOINT', '中央', 'JOINT', '右端', '左/-仕口-/右', ''};

    % 断面諸量は最初の欄だけに出力する。
    if isempty(label)
      imc = idmg2m(igc);
      if has_axial
        % --- A ---
        irow = irow + 1;
        scgbody{irow, 1} = 'A';
        scgbody{irow, 2} = sprintf('%.1f', Asc(im1)*1e-2);
        scgbody{irow, 4} = sprintf('%.1f', A(imc)*1e-2);
        scgbody{irow, 6} = sprintf('%.1f', Asc(im2)*1e-2);
        scgbody{irow, 9} = '位置';
        scgbody{irow,10} = sprintf('%.0f', lfg(ig1, 1));
        scgbody{irow,12} = sprintf('%.0f', result.nomgc.xc_design(ing));
        scgbody{irow,14} = sprintf('%.0f', lfg(ig2, 2));
      end

      % --- Z ---
      irow = irow + 1;
      scgbody{irow, 1} = 'Z';
      scgbody{irow, 2} = sprintf('%.0f', ceil(Zij(im1)*1e-3));
      scgbody{irow, 4} = sprintf('%.0f', ceil(Zc(imc)*1e-3));
      scgbody{irow, 6} = sprintf('%.0f', ceil(Zij(im2)*1e-3));
      if ~has_axial
        scgbody{irow, 9} = '位置';
        scgbody{irow,10} = sprintf('%.0f', lfg(ig1, 1));
        scgbody{irow,12} = sprintf('%.0f', result.nomgc.xc_design(ing));
        scgbody{irow,14} = sprintf('%.0f', lfg(ig2, 2));
      end
      if has_axial
        scgbody{irow, 9} = 'fc';
        fci_ = fcn(inm, 1, ilc);
        fcc_ = fcn(inm, 3, clc);
        fcj_ = fcn(inm, 2, jlc);
        scgbody{irow,10} = sprintf('%.1f', fci_);
        scgbody{irow,12} = sprintf('%.1f', fcc_);
        scgbody{irow,14} = sprintf('%.1f', fcj_);
      end

      % --- Aw ---
      irow = irow + 1;
      scgbody{irow, 1} = 'Aw';
      scgbody{irow, 2} = sprintf('%.1f', Aw(im1)*1e-2);
      scgbody{irow, 6} = sprintf('%.1f', Aw(im2)*1e-2);
      scgbody{irow, 9} = 'Lb';
      scgbody{irow,10} = lb(ing, 1);
      scgbody{irow,12} = lbn_nom(ing, sel_center);
      scgbody{irow,14} = lb(ing, 2);
    end

    % --- ケース ---
    irow = irow + 1;
    scgbody{irow, 1} = 'ｹｰｽ';
    scgbody{irow, 2} = PRM.load_case_combo_name(lcdir(ilc));
    scgbody{irow, 4} = PRM.load_case_combo_name(lcdir(clc));
    scgbody{irow, 6} = PRM.load_case_combo_name(lcdir(jlc));
    scgbody{irow, 9} = 'C';
    % C 補正係数: SS7互換でfbがfb1式で決定したときのみ表示する。
    scgbody{irow, 10} = fmt_C(fbn_by_fb1(inm, 1, ilc), C(ig1, 1, ilc));
    scgbody{irow, 12} = fmt_C(fbn_by_fb1(inm, 3, clc), C(igc, 3, clc));
    scgbody{irow, 14} = fmt_C(fbn_by_fb1(inm, 2, jlc), C(ig2, 2, jlc));

    % fbは軸力を考慮する場合はN行、それ以外はM行に表示する。
    irow = irow + 1;
    scgbody{irow, 9} = 'fb';
    scgbody{irow, 10} = fmt_ceil_abs(fbny(inm, 1, ilc), 1);
    scgbody{irow, 12} = fmt_ceil_abs(fbny(inm, 3, clc), 1);
    scgbody{irow, 14} = fmt_ceil_abs(fbny(inm, 2, jlc), 1);

    if has_axial
      % --- N ---
      scgbody{irow, 1} = 'N';
      scgbody{irow,2} = fmt1(-dfn(inm,1,ilc)*1e-3);
      nc_ = -result.nomgc.Ncn(inm,clc)*1e-3;
      scgbody{irow,4} = fmt1(nc_);
      scgbody{irow,6} = fmt1(-dfn(inm,7,jlc)*1e-3);
      irow = irow + 1;
    end

    % --- M ---
    scgbody{irow, 1} = 'M';
    scgbody{irow,2} = fmt1(-dfn(inm,5,ilc)*1e-6);
    mc_ = -result.nomgc.Mcn(inm,clc)*1e-6;
    scgbody{irow,4} = fmt1(mc_);
    scgbody{irow,6} = fmt1(dfn(inm,11,jlc)*1e-6);
    if has_axial
      scgbody{irow, 9} = 'σc/fc';
      scgbody{irow,10} = fmt_r(ration(inm,1,ilc));
      scgbody{irow,12} = fmt_r(abs(ration(inm,14,clc)));
      scgbody{irow,14} = fmt_r(ration(inm,7,jlc));
    end

    % --- Q ---
    irow = irow + 1;
    scgbody{irow, 1} = 'Q';
    scgbody{irow,2} = fmt1(dfn(inm,3,ilc)*1e-3);
    scgbody{irow,6} = fmt1(dfn(inm,9,jlc)*1e-3);
    scgbody{irow, 9} = 'σb/fb';
    if has_axial
      scgbody{irow,10} = fmt_r(ration(inm,5,ilc));
      scgbody{irow,12} = fmt_r(ration(inm,13,clc));
      scgbody{irow,14} = fmt_r(ration(inm,11,jlc));
    else
      scgbody{irow,10} = fmt_r(gri(ing,ilc));
      scgbody{irow,12} = fmt_r(grc(ing,clc));
      scgbody{irow,14} = fmt_r(grj(ing,jlc));
    end

    if has_axial
      % --- σc ---
      irow = irow + 1;
      scgbody{irow, 1} = 'σc';
      scgbody{irow, 2} = fmt1(abs(stn(inm,1,ilc)));
      scgbody{irow, 4} = fmt1(abs(result.nomgc.stcN(inm, clc)));
      scgbody{irow, 6} = fmt1(abs(stn(inm,7,jlc)));
      scgbody{irow, 9} = 'TOTAL';
      scgbody{irow,10} = fmt_r(gri(ing,ilc));
      scgbody{irow,12} = fmt_r(grc(ing,clc));
      scgbody{irow,14} = fmt_r(grj(ing,jlc));
    end

    % --- σb ---
    irow = irow + 1;
    scgbody{irow, 1} = 'σb';
    scgbody{irow, 2} = fmt1(abs(stn(inm,5,ilc)));
    scgbody{irow, 4} = fmt1(abs(result.nomgc.stcM(inm, clc)));
    scgbody{irow, 6} = fmt1(abs(stn(inm,11,jlc)));
    scgbody{irow, 9} = 'τ/fs';
    scgbody{irow,10} = fmt_r(gsi(ing,ilc));
    scgbody{irow,14} = fmt_r(gsj(ing,jlc));

    % --- τ ---（鉛直方向せん断応力度。分析層の保存値を参照）
    irow = irow + 1;
    scgbody{irow, 1} = 'τ';
    scgbody{irow, 2} = fmt1(abs(stn(inm,PRM.STN_TAUV_I,ilc)));
    scgbody{irow, 6} = fmt1(abs(stn(inm,PRM.STN_TAUV_J,jlc)));

    return
  end

  function ilc = pick_max_case(table_, idlc)
  %pick_max_case - 指定した方向の最大検定比のケース番号を返す
  %
  %   ilc = pick_max_case(table_, idlc) は、名目梁の検定位置ごとに
  %   候補から決定ケースを選び、全荷重ケースでの番号を返す。
  %
  %   入力引数:
  %     table_ - 各名目梁の検定比から1を引いた値 [nng×nlc]
  %     idlc   - 比較する荷重ケース番号
  %
  %   出力引数:
  %     ilc - 決定ケースの番号
    [~, best_] = max(table_(ing, idlc) + tiebreak(idlc));
    ilc = idlc(best_);

    return
  end

  function reps = pick_representative(cands)
  %pick_representative - 符号グループごとに代表1部材を選定
  %
  %   reps = pick_representative(cands) は、候補名目梁番号配列を
  %   断面符号でグループ化し、各グループから最大検定比を持つ
  %   名目梁を1本ずつ選定して返す。
  %
  %   入力引数:
  %     cands - 候補名目梁番号の配列
  %
  %   出力引数:
  %     reps - 各符号で最大検定比を持つ代表名目梁番号の配列
    if isempty(cands)
      reps = cands;
      return
    end
    isg_list = idnm2sg(cands);
    [~, ia] = unique(isg_list, 'stable');
    uisg = isg_list(ia);
    reps = zeros(size(uisg));
    for u_ = 1:numel(uisg)
      grp_ = cands(isg_list == uisg(u_));
      [~, best_] = max(max_ratio_all(grp_));
      reps(u_) = grp_(best_);
    end

    return
  end

  function s = fmt_C(show_c, Cv)
  %fmt_C - C 補正係数の表示文字列を生成
  %
  %   s = fmt_C(show_c, Cv) は、fbがfb1式で決定した場合だけ
  %   C補正係数を '%.3f' で書式化して返す。
  %
  %   入力引数:
  %     show_c - C補正係数を表示するかどうか
  %     Cv     - C補正係数値
  %
  %   出力引数:
  %     s - 書式化文字列または空文字
    if show_c
      s = sprintf('%.3f', Cv);
    else
      s = '';
    end

    return
  end

  function s = fmt1(x)
  %fmt1 - 応力を絶対値方向へ小数1桁切り上げて文字列化（SS7出力編A.9）
  %
  %   s = fmt1(x) は S梁断面算定表の応力表示。丸め・文字列化は共通
  %   ヘルパ fmt_ceil_abs に委譲し、小数1桁で切り上げ表示する。
  %
  %   入力引数:
  %     x - 表示する応力値
  %
  %   出力引数:
  %     s - 書式化した表示文字列
    s = fmt_ceil_abs(x, 1);

    return
  end

  function s = fmt_r(r)
  %fmt_r - 検定比を SS7 互換で小数2桁切り上げ表示する
  %
  %   s = fmt_r(r) は検定比 r を小数2桁で切り上げ（ceil_ratio）した
  %   文字列を返す。1.0 を超える（NG）場合は SS7 互換で末尾に '*' を
  %   付す。切り上げ規則は検定比一覧・S柱断面算定表と統一する。
  %
  %   入力引数:
  %     r - 表示する検定比
  %
  %   出力引数:
  %     s - 書式化した表示文字列
    s = fmt_ratio(r, true);

    return
  end
end
