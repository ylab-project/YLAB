function [secdim, id] = findNearestSection(obj, xvar, options, ...
  initial_guess)
%findNearestSection - 全断面タイプの最近傍を選択する
%
%   [secdim, id] = findNearestSection(obj, xvar, options,
%   initial_guess) は、設計変数から最近傍の規格断面を選択する。
%   座屈拘束ブレースは柱と梁の寸法に応じた座屈長さで製品を選ぶ。
%
%   入力引数:
%     obj           - SectionNeighborSearcherインスタンス
%     xvar          - 設計変数（行または列ベクトル）
%     options       - 共通オプション
%     initial_guess - 直前の設計変数と選定断面（.x、.secdim）。省略可能
%                     .brb_length を持つ場合は、断面別の座屈長さ
%                     [nsec×1] (mm) を固定して製品を選ぶ
%                     .brb_lookup は事前解析点の生成時に柱と梁の
%                     寸法に応じて座屈長さを返す関数
%
%   出力引数:
%     secdim - 断面寸法配列 [nsec×7]
%     id     - ID構造体（.slist、.section）

if nargin < 4
  initial_guess = [];
end

[secdim, id] = obj.findNearestSectionFrame(xvar, options, initial_guess);

% 柱・梁の寸法確定後に同一製品を使う部材群のサブ番号を選ぶ。
id_mapper = obj.idMapper_;
idbrbs2slist = id_mapper.idbrbs2slist;
if ~isempty(idbrbs2slist)
  fixed = isfield(initial_guess, 'brb_length');
  if fixed
    lengths = initial_guess.brb_length;
  elseif isfield(initial_guess, 'brb_lookup')
    % 座屈長さを再利用しても製品は候補ごとに選び直す。
    lengths = initial_guess.brb_lookup(secdim, obj.brbLength_);
  else
    lengths = obj.brbLength_(secdim, options);
  end
  is_brb = id_mapper.idsec2shape == PRM.BRB;
  [secbrb, selected] = select_brb_sections(obj, xvar, lengths, fixed);
  secdim(is_brb, 1:4) = secbrb;
  id.slist(is_brb) = idbrbs2slist;
  id.section(is_brb) = selected;
end

% 断面リストIDと断面IDを付加
secdim(:, PRM.MAPPED_SECDIM_SLIST) = id.slist;
secdim(:, PRM.MAPPED_SECDIM_SECTION) = id.section;

return
end

function [brbsec, rows] = select_brb_sections(obj, xvar, lengths, fixed)
%select_brb_sections - 材料と目標面積から幾何形状に合う製品を選ぶ
%
%   [brbsec, rows] = select_brb_sections(obj, xvar, lengths, fixed) は、
%   同じ代表断面に同じ製品を割り当てる。座屈長さを固定した予測では、
%   材料、目標公称断面積、最大座屈長さのいずれかが変わると選び直す。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     xvar - 設計変数（目標とする材料ID、公称断面積 cm²）
%     lengths - 断面別の最大座屈長さ (mm)
%     fixed - 基点の座屈長さを固定して予測するときに真
%
%   出力引数:
%     brbsec - BRB断面ごとの製品寸法
%     rows - BRB断面ごとの元の製品表の行番号

mapper = obj.idMapper_;
accessor = obj.standardAccessor_;
group = mapper.idbrbs2repbrbs;
vars = mapper.idrepbrbs2var;
idrep2material = vars(:, PRM.SECDIM_BRB_V1);
area = xvar(vars(:, PRM.SECDIM_BRB_V2));
n = mapper.nrepbrbs;
% 同じ製品を使う全断面のうち、最も長い座屈長さでサブ番号を決める。
lengths = lengths(:);
Lk = accumarray(group, lengths(mapper.idbrbs2sec), [n 1], @max, 0);

% 実評価では候補の柱・梁の寸法から全代表断面の製品を選び直す。
if fixed
  key = [reshape(xvar(idrep2material), [], 1) area(:) Lk];
  selection = accessor.currentBrbSelection;
end
if fixed && ~isempty(selection)
  changed = any(key ~= selection.key, 2);
  repbrbs = selection.dimension;
  selected = selection.rows;
else
  changed = true(n, 1);
  repbrbs = zeros(n, 4);
  selected = zeros(n, 1);
end

if any(changed)
  products = accessor.getCurrentBrbProducts();
  % 同じ材料変数を使う代表断面は共通の材料を同じ順に持つ。
  for k = reshape(find(changed), 1, [])
    p = products{k};
    [~, i] = min(abs(p.material - xvar(idrep2material(k))));
    indices = p.indices{i};
    j = select_brb_product(p.Anominal(indices), p.dimension(indices, ...
      PRM.SECLIST_BRB_SUBTYPE), p.Lkmax(indices), area(k), Lk(k));
    row = indices(j);
    repbrbs(k, :) = p.dimension(row, :);
    selected(k) = p.rows(row);
  end
  if fixed
    accessor.updateBrbSelection(key, repbrbs, selected);
  end
end
brbsec = repbrbs(group, :);
rows = selected(group);

return
end
