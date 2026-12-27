function [wfsec, repwfs, id] = findNearestSectionWfs(obj, xvar, ...
  idslist, options, initial_guess, changed_srep)
%findNearestSectionWfs - WFS断面の最近傍選択
%
%   [wfsec, repwfs, id] = findNearestSectionWfs(obj, xvar, idslist,
%     options, initial_guess, changed_srep) は、対象リストから最近傍の
%   H形鋼を選ぶ。設計変数に変更のない代表断面には
%   直前と同じ断面を使う。
%
%   断面選択アルゴリズム:
%     0. 梁せいの目標値: 可変な梁せいは、同じ変数を梁せいに使う
%        全代表断面に共通する呼称せいのうち最も近い値へ移す
%     1. 完全一致チェック: 目標値（呼称寸法）と候補断面（呼称寸法）を比較
%     2. 可変なHは目標の呼称せい、固定Hは許容差内を優先してBを選ぶ
%     3. 板厚選択: 実寸値ベースの幅厚比で最適な板厚を選択
%     4. 最終出力: 実寸値を返す（secdimlistの列1-5）
%
%   データ取り扱いルール:
%     - xvar: せいと幅は呼称寸法、板厚は実寸値（入力）
%     - secdimlist(:,1:5): 実寸値
%     - secdimlist(:,6:7): 呼称せいと呼称幅（H_nom, B_nom）
%     - 幅厚比計算: 常に実寸値を使用
%     - repwfs, wfsec: 実寸値（出力）
%
%   入力引数:
%     obj           - 断面の近傍を探索するクラス
%     xvar          - 設計変数（せいと幅は呼称寸法、行または列ベクトル）
%     idslist       - 断面リストID (スカラー)
%     options       - 断面選定の設定（tolHgap、tolBgap）
%     initial_guess - 直前の設計変数と選定断面（.x、.secdim）。省略可能
%     changed_srep  - 代表断面を選び直す場合は真 [nsrep×1]。省略可能
%                     省略時は直前の設計変数があればその値と比較する
%
%   出力引数:
%     wfsec  - WFS断面寸法 [nwfs×5]（実寸値）
%     repwfs - 代表WFS断面 [nrepwfs×5]（実寸値）
%     id     - ID構造体（.slist, .section）

% 共通定数と配列の取得
nrepwfs = obj.idMapper_.nrepwfs;
idwfs2repwfs = obj.idMapper_.idwfs2repwfs;
idrepwfs2wfs = obj.idMapper_.idrepwfs2wfs;

% 代表断面の断面番号と断面リストIDを取得
idrepwfs2sec = obj.idMapper_.idrepwfs2sec;
idrepwfs2slist = obj.idMapper_.idSectionList(idrepwfs2sec);

% 代表断面と設計変数の対応を取得
idrepwfs2var = obj.idMapper_.idrepwfs2var;
relevant_idx = find(idrepwfs2slist == idslist);

% 直接呼び出された場合は、直前の設計変数があれば変更を判定する。
if nargin < 6
  changed_srep = [];
  if nargin >= 5 && ~isempty(initial_guess)
    changed_srep = obj.getChangedRepresentatives(xvar, initial_guess);
  end
end

% 対象リストの代表断面だけを調べ、変更のない断面は直前の値を使う。
if isempty(changed_srep)
  is_unchanged = false(size(relevant_idx));
else
  idsrep = obj.idMapper_.idsec2srep(idrepwfs2sec(relevant_idx));
  is_unchanged = ~changed_srep(idsrep);
end

repHBnominal = zeros(nrepwfs, 2);
repHBnominal(relevant_idx, 1:2) = xvar(idrepwfs2var(relevant_idx, 1:2));
repwfs = zeros(nrepwfs, 5);
repwfs(relevant_idx, 3:4) = xvar(idrepwfs2var(relevant_idx, 3:4));
id.slist = zeros(nrepwfs, 1);
id.section = zeros(nrepwfs, 1);
unchanged_idx = relevant_idx(is_unchanged);
if ~isempty(unchanged_idx)
  initial_rows = idrepwfs2sec(unchanged_idx);
  initial_secdim = initial_guess.secdim(initial_rows, :);
  repwfs(unchanged_idx, :) = initial_secdim(:, 1:5);
  id.slist(unchanged_idx) = initial_secdim(:, PRM.MAPPED_SECDIM_SLIST);
  id.section(unchanged_idx) = initial_secdim(:, PRM.MAPPED_SECDIM_SECTION);
end

% 対象リストに変更がなければ断面を選び直さずに返す。
changed_idx = relevant_idx(~is_unchanged);
if isempty(changed_idx)
  wfsec = repwfs(idwfs2repwfs, :);
  id.slist = id.slist(idwfs2repwfs);
  id.section = id.section(idwfs2repwfs);
  return
end

% 小さいH断面の丸め処理
is_small_H = repHBnominal(:, 1) < 200;
repHBnominal(is_small_H, 1) = round(repHBnominal(is_small_H, 1) / 25) * 25;
repHBnominal(~is_small_H, 2) = round(repHBnominal(~is_small_H, ...
  2) / 50) * 50;

% 可変な梁せいの目標値は、同じ変数を梁せいに使う全代表断面に共通する
% 呼称せいのうち最も近い値とする。等距離なら小さい側を採る。固定した
% 梁せいは入力値を目標値とする。
rows = cell(nrepwfs, 1);
idvarH = idrepwfs2var(changed_idx, PRM.SECDIM_WFS_H);
for idvar = reshape(unique(idvarH(obj.isvar_(idvarH))), 1, [])
  is_target = idvarH == idvar;
  [Hset, valid] = obj.getNominalHofVar(idvar);
  if isempty(Hset)
    throw_err('List', 'NoWfsCandidate', ...
      idrepwfs2wfs(changed_idx(find(is_target, 1))));
  end
  [~, idx_H] = min(abs(Hset - xvar(idvar)));
  repHBnominal(changed_idx(is_target), 1) = Hset(idx_H);
  if ~isempty(valid)
    % 行番号は変更の有無や規格表にかかわらず全共有断面の番号順に並ぶ。
    rows(idrepwfs2var(:, PRM.SECDIM_WFS_H) == idvar) = valid(:, idx_H);
  end
end

% 変更した代表断面だけを検索
for id_ = changed_idx(:)'
  % 代表断面に属する全断面が選べる候補断面の寸法と行番号を取得
  idwfs = idrepwfs2wfs(id_);
  idsection = rows{id_};
  if isempty(idsection)
    % 固定の梁せいと共有しない梁せいは全ての有効行から選定する。
    idsec = obj.idMapper_.getSectionsWithSameRepresentative( ...
      idrepwfs2sec(id_));
    [secdimlist, idsection] = ...
      obj.standardAccessor_.getValidSectionDimension(idsec);
  else
    % 共有する可変の梁せいは選んだ呼称せいに一致する行だけを調べる。
    secdimlist = obj.standardAccessor_.getWfsDimension(idslist, idsection);
  end
  if isempty(idsection)
    throw_err('List', 'NoWfsCandidate', idwfs);
    return
  end

  % 寸法値と幅厚比の事前計算
  H_nom_values = secdimlist(:, PRM.SECDIM_WFS_H_NOM);  % 呼称せい
  B_nom_values = secdimlist(:, PRM.SECDIM_WFS_B_NOM);  % 呼称幅
  H_actual_values = secdimlist(:, 1);  % 実寸
  B_actual_values = secdimlist(:, 2);  % 実寸
  tw_values = secdimlist(:, 3);
  tf_values = secdimlist(:, 4);
  rtw_values = H_actual_values ./ tw_values;  % ウェブ幅厚比（実寸）
  rtf_values = B_actual_values ./ tf_values;  % フランジ幅厚比（実寸）

  % 設計変数から目標値を取得
  H_target = repHBnominal(id_, 1);  % 呼称せい（丸め処理済み）
  B_target = repHBnominal(id_, 2);  % 呼称幅（丸め処理済み）
  tw_target = repwfs(id_, 3);  % 板厚（xvarから初期化済み）
  tf_target = repwfs(id_, 4);  % 板厚（xvarから初期化済み）

  % 完全一致をチェック（H,Bは目標値と呼称寸法で比較、板厚は実寸値）
  exact_match = (H_target == H_nom_values) & ...
    (B_target == B_nom_values) & (tw_target == tw_values) & ...
    (tf_target == tf_values);

  if any(exact_match)
    idx_found = find(exact_match, 1);
  else
    % Step 1: 梁せいの条件を満たす候補から最も近い呼称幅を選ぶ
    if obj.isvar_(idrepwfs2var(id_, PRM.SECDIM_WFS_H))
      % 梁せいが可変なら、目標の呼称せいと一致する候補に限る。
      isGivenH = H_nom_values == H_target;
    else
      isGivenH = abs(H_nom_values - H_target) <= options.tolHgap;
    end

    if any(isGivenH)
      % H互換断面からB最近傍を選択
      B_distances = abs(B_nom_values - B_target);
      B_distances(~isGivenH) = inf;
      [~, idx_HB] = min(B_distances);
    else
      % H値が最も近い断面を選択
      [~, idx_HB] = min(abs(H_nom_values - H_target));
    end

    % 選択したH,B値を取得（呼称寸法と実寸値）
    B_nom_selected = B_nom_values(idx_HB);
    H_actual_selected = H_actual_values(idx_HB);
    B_actual_selected = B_actual_values(idx_HB);

    % 呼称幅が許容差内の候補から実寸の幅厚比で板厚を選ぶ。
    isGivenB = abs(B_nom_values - B_nom_selected) <= options.tolBgap;
    HB_match = isGivenH & isGivenB;

    if any(HB_match)
      % 幅厚比距離を計算（実寸値を使用）
      rtw_target = H_actual_selected / tw_target;
      rtf_target = B_actual_selected / tf_target;
      rt_distances = (rtw_values - rtw_target).^2 + ...
                     (rtf_values - rtf_target).^2;
      rt_distances(~HB_match) = inf;
      [~, idx_found] = min(rt_distances);
    else
      % H,B選択時の断面を使用
      idx_found = idx_HB;
    end
  end

  % 結果を保存（実寸値）
  repwfs(id_, 1:5) = secdimlist(idx_found, 1:5);
  id.slist(id_) = idslist;
  id.section(id_) = idsection(idx_found);
end

% WFS断面の抽出（実寸値）
wfsec = repwfs(idwfs2repwfs, :);
id.slist = id.slist(idwfs2repwfs);
id.section = id.section(idwfs2repwfs);

return
end
