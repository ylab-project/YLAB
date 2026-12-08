function [secdim, id] = findNearestSection(obj, xvar, options, ...
  initial_guess)
%findNearestSection - 全断面タイプの最近傍を選択する
%
%   [secdim, id] = findNearestSection(obj, xvar, options,
%   initial_guess) は、設計変数から最近傍の規格断面を選択する。
%   initial_guessを省略した場合は、既存の全検索を実行する。
%
%   入力引数:
%     obj           - SectionNeighborSearcherインスタンス
%     xvar          - 設計変数ベクトル [1×nxvar]
%     options       - 共通オプション
%     initial_guess - 直前の写像結果（.x、.secdim）。省略可能
%                     .brb_length を持つ場合は、断面別の座屈長さ
%                     [nsec×1] (mm) を固定して製品を選ぶ
%
%   出力引数:
%     secdim - 断面寸法配列 [nsec×7]
%     id     - ID構造体（.slist、.section）

if nargin < 4
  initial_guess = [];
end
use_initial_guess = ~isempty(initial_guess);

% 初期化
id_mapper = obj.idMapper_;
idSectionList = id_mapper.idSectionList;
nsec = id_mapper.nsec;
nlist = obj.standardAccessor_.nlist;
if use_initial_guess
  changed_variable = xvar(:)' ~= initial_guess.x(:)';
  changed_srep = false(id_mapper.nsrep, 1);
  idvar2srep = id_mapper.idvar2srep;
  for idvar = find(changed_variable)
    changed_srep(idvar2srep{idvar}) = true;
  end
  changed_list = false(nlist, 1);
  changed_section = id_mapper.idsrep2sec(changed_srep);
  changed_list_ids = idSectionList(changed_section);
  changed_list_ids = changed_list_ids(changed_list_ids > 0);
  changed_list(changed_list_ids) = true;
  secdim = initial_guess.secdim;
  id.slist = secdim(:, PRM.MAPPED_SECDIM_SLIST);
  id.section = secdim(:, PRM.MAPPED_SECDIM_SECTION);
else
  changed_list = true(nlist, 1);
  secdim = obj.dimension_;
  id.slist = zeros(nsec, 1);
  id.section = zeros(nsec, 1);
end

% 各断面タイプのマッピング取得
idwfs2slist = obj.idMapper_.idwfs2slist;
idhss2slist = obj.idMapper_.idhss2slist;
idbrbs2slist = obj.idMapper_.idbrbs2slist;
idhsr2slist = obj.idMapper_.idhsr2slist;
idtbs2slist = obj.idMapper_.idtbs2slist;

% 断面リストごとの最近傍選択
for idslist = 1:nlist
  if ~changed_list(idslist)
    continue
  end
  is_target = (idSectionList == idslist);
  section_type = obj.standardAccessor_.getSectionType(idslist);

  switch section_type
    case PRM.WFS
      is_target_wfs = (idwfs2slist == idslist);
      [secwfs, ~, id_temp] = obj.findNearestSectionWfs( ...
        xvar, idslist, options, initial_guess);
      secdim(is_target, 1:5) = secwfs(is_target_wfs, :);
      id.slist(is_target) = id_temp.slist(is_target_wfs);
      id.section(is_target) = id_temp.section(is_target_wfs);

    case PRM.HSS
      is_target_hss = (idhss2slist == idslist);
      [sechss, ~, id_temp] = obj.findNearestSectionHss( ...
        xvar, idslist, options, initial_guess);
      secdim(is_target, 1:3) = sechss(is_target_hss, 1:3);
      id.slist(is_target) = id_temp.slist(is_target_hss);
      id.section(is_target) = id_temp.section(is_target_hss);

    case PRM.BRB
      continue

    case PRM.HSR
      is_target_hsr = (idhsr2slist == idslist);
      [sechsr, ~, id_temp] = obj.findNearestSectionHsr( ...
        xvar, idslist, options);
      secdim(is_target, 1:2) = sechsr(is_target_hsr, 1:2);
      id.slist(is_target) = id_temp.slist(is_target_hsr);
      id.section(is_target) = id_temp.section(is_target_hsr);

    case {PRM.BWFS, PRM.BHSS, PRM.BHSR}
      [secbrace, id_temp] = obj.findNearestSectionBraceSteel( ...
        xvar, idslist, is_target);
      secdim(is_target, 1:5) = secbrace;
      id.slist(is_target) = id_temp.slist;
      id.section(is_target) = id_temp.section;

    case PRM.RCRS
      id.slist(is_target) = 0;
      id.section(is_target) = 0;

    case PRM.TB
      is_target_tb = (idtbs2slist == idslist);
      [sectb, id_temp] = obj.findNearestSectionTb(idslist);
      secdim(is_target, 1:3) = sectb(is_target_tb, 1:3);
      id.slist(is_target) = id_temp.slist(is_target_tb);
      id.section(is_target) = id_temp.section(is_target_tb);

    otherwise
      id.slist(is_target) = 0;
      id.section(is_target) = 0;
  end
end

% 柱・梁の寸法確定後に同一製品を使う部材群のサブ番号を選ぶ。
if ~isempty(idbrbs2slist)
  if isfield(initial_guess, 'brb_length')
    lengths = initial_guess.brb_length;
  else
    lengths = obj.brbLength_(secdim, options);
  end
  is_brb = id_mapper.idsec2shape == PRM.BRB;
  [secbrb, selected] = select_brb_sections(obj, xvar, lengths);
  secdim(is_brb, 1:4) = secbrb;
  id.slist(is_brb) = idbrbs2slist;
  id.section(is_brb) = selected;
end

% 断面リストIDと断面IDを付加
secdim(:, PRM.MAPPED_SECDIM_SLIST) = id.slist;
secdim(:, PRM.MAPPED_SECDIM_SECTION) = id.section;

return
end

function [brbsec, rows] = select_brb_sections(obj, xvar, lengths)
%select_brb_sections - 材料と目標面積から幾何形状に合う製品を選ぶ
%
%   [brbsec, rows] = select_brb_sections(obj, xvar, lengths) は、
%   代表断面が選べる製品から選び、同じ代表断面に同じ製品を割り当てる。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     xvar - 設計変数（目標とする材料ID、公称断面積 cm²）
%     lengths - 断面別の最大座屈長さ (mm)
%
%   出力引数:
%     brbsec - BRB断面ごとの製品寸法
%     rows - BRB断面ごとの元の製品表の行番号

mapper = obj.idMapper_;
group = mapper.idbrbs2repbrbs;
idrepbrbs2sec = mapper.idrepbrbs2sec;
vars = mapper.idrepbrbs2var;
idrep2material = vars(:, PRM.SECDIM_BRB_V1);
repbrbs = zeros(mapper.nrepbrbs, 4);
selected = zeros(mapper.nrepbrbs, 1);
% リストが異なっても、同じ材料変数を使う代表断面は共通の材料を選ぶ。
for idvar = reshape(unique(idrep2material), 1, [])
  allowed = obj.getBrbV1ofVar(idvar);
  if isempty(allowed)
    error('YLAB:Input:BrbMaterial', ...
      '材料変数%dに共通するBRB製品がありません', idvar);
  end
  [~, j] = min(abs(allowed - xvar(idvar)));
  material = allowed(j);

  for k = reshape(find(idrep2material == idvar), 1, [])
    % 同じ代表断面に属する全断面の最大座屈長さで製品を選ぶ。
    idsec = mapper.getSectionsWithSameRepresentative(idrepbrbs2sec(k));
    [product, idsection] = obj.standardAccessor_.getValidBrbProducts( ...
      idsec);
    indices = find(product.dimension(:, PRM.SECLIST_BRB_PRODUCT) ...
      == material);
    p = product(indices, :);
    Lk = max(lengths(idsec));
    area = xvar(vars(k, PRM.SECDIM_BRB_V2));
    j = select_brb_product(p.Anominal, p.dimension(:, ...
      PRM.SECLIST_BRB_SUBTYPE), p.Lkmax, area, Lk);
    row = indices(j);
    repbrbs(k, :) = product.dimension(row, :);
    selected(k) = idsection(row);
  end
end
brbsec = repbrbs(group, :);
rows = selected(group);

return
end
