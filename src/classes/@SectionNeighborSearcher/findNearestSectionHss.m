function [hssec, rephss, id] = findNearestSectionHss(obj, xvar, ...
  idslist, options, initial_guess, changed_srep)
%findNearestSectionHss - HSS断面の最近傍選択
%
%   [hssec, rephss, id] = findNearestSectionHss(obj, xvar, idslist,
%     options, initial_guess, changed_srep) は、対象リストから最近傍の
%   角形鋼管を選ぶ。設計変数に変更のない代表断面には
%   直前と同じ断面を使う。
%
%   入力引数:
%     obj           - 断面の近傍を探索するクラス
%     xvar          - 設計変数（行または列ベクトル）
%     idslist       - 断面リストID（スカラー）
%     options       - 断面選定の設定（tolDgap）
%     initial_guess - 直前の設計変数と選定断面（.x、.secdim）。省略可能
%     changed_srep  - 代表断面を選び直す場合は真 [nsrep×1]。省略可能
%                     省略時は直前の設計変数があればその値と比較する
%
%   出力引数:
%     hssec  - HSS断面寸法 [nhss×5]（列1-3使用、4-5は互換性用）
%     rephss - 代表HSS断面 [nrephss×5]（列1-3使用、4-5は互換性用）
%     id     - ID構造体（.slist, .section）
%
%   備考:
%     - secdimlist の列1=D（外径）、列2=t（板厚）、列3=R（曲率半径）
%     - 径厚比 = D/t（選択したD / 元のt）

% 共通定数と配列の取得
nrephss = obj.idMapper_.nrephss;
idhss2rephss = obj.idMapper_.idhss2rephss;

% 代表断面の断面番号と断面リストIDを取得
idrephss2sec = obj.idMapper_.idrephss2sec;
idrephss2slist = obj.idMapper_.idSectionList(idrephss2sec);

% 代表断面と設計変数の対応を取得
idrephss2var = obj.idMapper_.idrephss2var;
relevant_idx = find(idrephss2slist == idslist);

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
  idsrep = obj.idMapper_.idsec2srep(idrephss2sec(relevant_idx));
  is_unchanged = ~changed_srep(idsrep);
end

rephss = zeros(nrephss, 5);
rephss(relevant_idx, 1:2) = xvar(idrephss2var(relevant_idx, 1:2));
id.slist = zeros(nrephss, 1);
id.section = zeros(nrephss, 1);
unchanged_idx = relevant_idx(is_unchanged);
if ~isempty(unchanged_idx)
  initial_rows = idrephss2sec(unchanged_idx);
  initial_secdim = initial_guess.secdim(initial_rows, :);
  rephss(unchanged_idx, 1:3) = initial_secdim(:, 1:3);
  id.slist(unchanged_idx) = initial_secdim(:, PRM.MAPPED_SECDIM_SLIST);
  id.section(unchanged_idx) = initial_secdim(:, PRM.MAPPED_SECDIM_SECTION);
end

% 対象リストに変更がなければ断面を選び直さずに返す。
changed_idx = relevant_idx(~is_unchanged);
if isempty(changed_idx)
  hssec = rephss(idhss2rephss, :);
  id.slist = id.slist(idhss2rephss);
  id.section = id.section(idhss2rephss);
  return
end

% 変更した代表断面だけを検索
for id_ = changed_idx(:)'
  D_target = xvar(idrephss2var(id_, 1));
  t_target = xvar(idrephss2var(id_, 2));

  % 代表断面に属する全断面が選べる候補断面の寸法と行番号を取得
  idsec = obj.idMapper_.getSectionsWithSameRepresentative( ...
    idrephss2sec(id_));
  [secdimlist, idsection] = ...
    obj.standardAccessor_.getValidSectionDimension(idsec);
  if isempty(idsection)
    throw_err('List', 'NoHssCandidate', idslist);
    return
  end

  % D値と径厚比の計算
  D_values = secdimlist(:, PRM.SECDIM_HSS_D);
  t_values = secdimlist(:, PRM.SECDIM_HSS_T);
  rt_values = D_values ./ t_values;

  % 完全一致をチェック
  exact_match = (D_target == D_values) & (t_target == t_values);
  if any(exact_match)
    idx_found = find(exact_match, 1);
  else
    % Step 1: D値が最も近い断面を選択
    [~, idx_D] = min(abs(D_values - D_target));
    D_selected = D_values(idx_D);
    rephss(id_, 1) = D_selected;

    % Step 2: 板厚最適化（径厚比で選択）
    D_compatible = abs(D_values - D_selected) <= options.tolDgap;

    if any(D_compatible)
      rt_target = D_selected / t_target;
      rt_distances = (rt_values - rt_target).^2;
      rt_distances(~D_compatible) = inf;
      [~, idx_found] = min(rt_distances);
    else
      idx_found = idx_D;
    end
  end

  % 結果を保存
  rephss(id_, 1:3) = secdimlist(idx_found, 1:3);
  id.slist(id_) = idslist;
  id.section(id_) = idsection(idx_found);
end

% HSS断面の抽出（5列を維持）
hssec = rephss(idhss2rephss, :);
id.slist = id.slist(idhss2rephss);
id.section = id.section(idhss2rephss);

return
end
