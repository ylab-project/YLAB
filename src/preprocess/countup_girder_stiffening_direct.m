function [member_girder, nominal_girder] = ...
  countup_girder_stiffening_direct(com, lm)
%countup_girder_stiffening_direct - 梁の横補剛間隔と検定対象を求める
%
%   [member_girder, nominal_girder] = ...
%     countup_girder_stiffening_direct(com, lm) は、配置と直接入力から
%   左右の補剛間隔を求め、鉛直面内の結合状態で検定対象を決める。
%
%   入力引数:
%     com - 部材配置と梁の横補剛の入力を持つ共通データ
%     lm  - 部材長 [nme×1] (mm)
%
%   出力引数:
%     member_girder  - 梁ごとの左右の検定対象と補剛間隔 (mm)
%     nominal_girder - 名目梁の補剛区間数、補剛間隔と検定位置 (mm)

% 共通配列
member_column = com.member.column;
member_girder = com.member.girder;
nominal_girder = com.nominal.girder;
girder_stiffening = com.girder_stiffening;
ignominal = nominal_girder.idmeg;
if has_table_field(nominal_girder, 'idmeg0')
  igoriginal = nominal_girder.idmeg0;
else
  igoriginal = ignominal;
end
gjoint = com.member.girder.joint;

% 定数
idme = member_girder.idme;
nmg = com.nmeg;
nng = size(ignominal, 1);

% 補剛間隔
lb0 = member_girder.Lb;
lmg = lm(idme);
lgmn = calc_nominal_girder_length(ignominal, lmg);

% 計算の準備（lb を2列 [左, 右] で管理）
lb = [lb0 lb0];
lbmax = lb0;
ngs = size(girder_stiffening,1);
idmeg = girder_stiffening.idmeg;
lbgs = girder_stiffening.Lb;
if has_table_field(girder_stiffening, 'Lb_end')
  lbend_gs = girder_stiffening.Lb_end;
else
  lbend_gs = nan(ngs, 4);
end
if has_table_field(girder_stiffening, 'xc')
  xcgs = girder_stiffening.xc;
else
  xcgs = nan(ngs, 2);
end
if has_table_field(girder_stiffening, 'xc_points')
  xcpts_gs = girder_stiffening.xc_points;
else
  xcpts_gs = nan(ngs, 3);
end
lbend_nom = nan(nng, 4);
xc_nom = nan(nng, 2);
xc_bounds_nom = nan(nng, 2);
xc_points_nom = nan(nng, 3);

% 補剛間隔の読み取り
has_stiff_entry = false(nmg, 1);
has_lbmax_entry = false(nmg, 1);
for i = 1:ngs
  % 指定値の読み取り
  lb1 = lbgs(i,1);
  lb2 = lbgs(i,2);
  lbmax_ = lbgs(i,3);

  % 左右の補剛間隔が未指定なら補剛なし
  if ismissing(lb1)
    lb1 = lbmax_;
  end
  if ismissing(lb2)
    lb2 = lbmax_;
  end

  % 結果の保存
  ngi = nnz(idmeg(i,:));
  igs = idmeg(i, 1:ngi);
  for j = 1:numel(igs)
    ig = igs(j);
    lb(ig,1:2) = [lb1 lb2];
    lbmax(ig) = lbmax_;
    has_stiff_entry(ig) = true;
    has_lbmax_entry(ig) = ~ismissing(lbmax_);
  end
  ing_list = member_girder.idnominal(igs, 1);
  ing_list = unique(ing_list(ing_list > 0));
  for j = 1:numel(ing_list)
    ing = ing_list(j);
    lbend_nom(ing, :) = lbend_gs(i, :);
    xc_nom(ing, :) = xcgs(i, :);
    xc_points_nom(ing, :) = xcpts_gs(i, :);
  end
end

% 節点情報（直交梁判定用）
idcnode = [member_column.idnode1 member_column.idnode2];
idgnode = [member_girder.idnode1 member_girder.idnode2];
idcnode_ = unique(idcnode(:));

% 通し梁の中間節点を調べ、各部材の補剛間隔を確定する。
for ing = 1:nng
  isubs = ignominal(ing,:);
  isubs(isubs==0) = [];
  i0 = isubs(1);
  lnom = lgmn(i0);

  % Lb未指定/0（横補剛なし）→ 全長を補剛間隔
  if isnan(lb0(i0)) || lb0(i0) == 0
    lb(isubs, :) = lnom;
  end

  % 通し梁中間節点のlb処理
  if numel(isubs) > 1
    igorig = igoriginal(ing, 1:numel(isubs));
    for k = 1:numel(isubs)-1
      i1 = isubs(k);
      i2 = isubs(k+1);
      % KBRACE-MID 等の解析分割境界では Lb を合算しない
      if igorig(k) == igorig(k + 1)
        continue
      end
      % 補剛指定ありの場合はスキップ
      if has_stiff_entry(i1) || has_stiff_entry(i2)
        continue
      end
      % 中間節点に柱または直交梁があるか
      mid_node = idgnode(i1, 2);
      exist_col = any(idcnode_ == mid_node);
      eg1 = idgnode(:,1) == mid_node;
      eg2 = idgnode(:,2) == mid_node;
      eg1(isubs) = false;
      eg2(isubs) = false;
      has_ortho = exist_col || any([eg1; eg2]);
      if ~has_ortho
        lb_span = lmg(i1) + lmg(i2);
        lb(i1,2) = lb_span;
        lb(i2,1) = lb_span;
      end
    end
  end
end

% 保有耐力横補剛は断面算定の省略（F）指定によらない（SS7入力編12.6.1）。
% 他の部材が取り付かない端もピン以外は含める。
is_target_slr = member_girder.section_type == PRM.WFS ...
  & gjoint(:,1:2) ~= PRM.PIN;

% 分割前の梁ごとに実際の補剛間隔と検定する端を求める。
lbn = zeros(nng, 2);
slr_lbmax = zeros(nmg, 1);
nstiff_nom = zeros(nng, 1);
for ing = 1:nng
  isubs = nonzeros(ignominal(ing,:));
  i0 = isubs(1);
  lnom = lgmn(i0);
  lbn(ing, :) = [lb(i0, 1), lb(isubs(end), 2)];

  % 最大間隔は直接指定を優先し、未指定なら全区間から求める。
  if has_lbmax_entry(i0)
    slr_lbmax(isubs) = lbmax(i0);
  else
    slr_lbmax(isubs) = max(max(lb(isubs, :)));
  end

  % 片端ピンなら反対の外端だけを検定し、両端ピンなら両方を除く。
  if gjoint(i0,1) == PRM.PIN
    is_target_slr(isubs,1) = false;
    is_target_slr(isubs(1:end-1),2) = false;
  end
  if gjoint(isubs(end),2) == PRM.PIN
    is_target_slr(isubs,2) = false;
    is_target_slr(isubs(2:end),1) = false;
  end

  lbend_ = lbend_nom(ing, :);
  xc_ = xc_nom(ing, :);

  % 中央検定区間。xcは中央補剛位置であり区間数とは独立に決まる
  xa = xc_(1);
  xb = lnom - xc_(2);
  if all(~ismissing(xc_)) && all(xc_ >= 0) && xa < xb && xb <= lnom
    xc_bounds_nom(ing, :) = [xa xb];
  end

  if all(~ismissing(lbend_)) && all(lbend_ > 0)
    % 横補剛の直接入力あり。SS7入力編 表9.9.1 の採用順に従い
    % 左側1→右側1→左側2→右側2 で累積し名目梁長で打ち切る
    nint = find(cumsum(lbend_([1 3 2 4])) >= lnom - 0.5, 1, 'first');
    % 4間隔すべてを使っても名目梁長に届かない場合
    if isempty(nint)
      nint = 5;
    end
  else
    % 等間隔配置。lbnの左右は同値になる
    nint = ceil(lnom / lbn(ing, 1));
  end
  nstiff_nom(ing) = nint;
end

% 結果保存
nominal_girder.nstiff = nstiff_nom;
nominal_girder.stiffening_lb = lbn;
nominal_girder.stiffening_lb_end = lbend_nom;
nominal_girder.stiffening_xc = xc_nom;
nominal_girder.stiffening_xc_bounds = xc_bounds_nom;
nominal_girder.stiffening_xc_points = xc_points_nom;
member_girder.slr_is_target = is_target_slr;
member_girder.slr_lb = lb;
member_girder.slr_lbmax = slr_lbmax;

return
end
