function [secdim, id] = findNearestSectionFrame(obj, xvar, options, ...
  initial_guess)
%findNearestSectionFrame - 架構の寸法を決める規格断面を選ぶ
%
%   [secdim, id] = findNearestSectionFrame(obj, xvar, options,
%   initial_guess) は、柱・梁と通常のブレースの断面を選ぶ。
%   座屈拘束ブレースの製品は柱と梁の寸法が決まった後で選ぶ。
%   直前の設計変数と選定断面があれば、選び直す代表断面を一度だけ
%   求め、リストの選択と各リスト内の断面選択に使う。
%
%   入力引数:
%     obj           - 断面の近傍を探索するクラス
%     xvar          - 設計変数（行または列ベクトル）
%     options       - 断面選定の設定
%     initial_guess - 直前の設計変数と選定断面（.x、.secdim）または空
%
%   出力引数:
%     secdim - 断面寸法 [nsec×7]。座屈拘束ブレースの行は更新しない
%     id     - 選定した断面のリスト番号と行番号（.slist、.section）

% 初期化
id_mapper = obj.idMapper_;
idSectionList = id_mapper.idSectionList;
nsec = id_mapper.nsec;
nlist = obj.standardAccessor_.nlist;
if ~isempty(initial_guess)
  changed_srep = obj.getChangedRepresentatives(xvar, initial_guess);
  changed_list = false(nlist, 1);
  changed_section = id_mapper.idsrep2sec(changed_srep);
  changed_list_ids = idSectionList(changed_section);
  changed_list_ids = changed_list_ids(changed_list_ids > 0);
  changed_list(changed_list_ids) = true;
  secdim = initial_guess.secdim;
  id.slist = secdim(:, PRM.MAPPED_SECDIM_SLIST);
  id.section = secdim(:, PRM.MAPPED_SECDIM_SECTION);
else
  changed_srep = [];
  changed_list = true(nlist, 1);
  secdim = obj.dimension_;
  id.slist = zeros(nsec, 1);
  id.section = zeros(nsec, 1);
end

% 各断面タイプのマッピング取得
idwfs2slist = id_mapper.idwfs2slist;
idhss2slist = id_mapper.idhss2slist;
idhsr2slist = id_mapper.idhsr2slist;
idtbs2slist = id_mapper.idtbs2slist;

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
        xvar, idslist, options, initial_guess, changed_srep);
      secdim(is_target, 1:5) = secwfs(is_target_wfs, :);
      id.slist(is_target) = id_temp.slist(is_target_wfs);
      id.section(is_target) = id_temp.section(is_target_wfs);

    case PRM.HSS
      is_target_hss = (idhss2slist == idslist);
      [sechss, ~, id_temp] = obj.findNearestSectionHss( ...
        xvar, idslist, options, initial_guess, changed_srep);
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

return
end
