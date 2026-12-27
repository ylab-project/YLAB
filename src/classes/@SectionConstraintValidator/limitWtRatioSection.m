function limitWtRatioSection(obj, section, options, secmgr)
%limitWtRatioSection - 幅厚比制限チェック
%
%   limitWtRatioSection(obj, section, options, secmgr) は、H形鋼の
%   梁断面、角形鋼管の柱断面およびH形鋼の柱断面について幅厚比の判定
%   を行い、条件を満たさない断面を無効化する（SectionStandardAccessor
%   の有効断面フラグを更新）。H形鋼の柱は梁と同じ断面リストの候補を
%   柱の部材種別と柱用の制限値で判定する。判定には制約の評価と同じ
%   calc_wtratio を使い、余裕率を含む制約値が0以下の候補を残す。
%
%   入力引数:
%     obj     - SectionConstraintValidator インスタンス
%     section - 断面情報構造体
%     options - オプション構造体
%     secmgr  - SectionManager インスタンス（断面性能計算用）
%
%   備考:
%     関連: SectionConstraintValidator, limitJbsSection,
%           limitSlrSection, calc_wtratio

% 定数
idphase = 999;

% 計算の準備。梁と柱の利用断面をまとめ、幅厚比を判定できる形状で
% 部材種別がFA～FCの断面だけを対象とする。FDは制約がないため除く
isec = [section.girder.idsec; section.column.idsec];
stype = [section.girder.type; section.column.type];
rank = [section.girder.rank; section.column.rank];
idslist = [section.girder.id_section_list; section.column.id_section_list];
is_target = ismember(stype, [PRM.WFS PRM.HSS PRM.CWFS PRM.CWFSI]) ...
  & ismember(rank, PRM.MEMBER_RANK_FA:PRM.MEMBER_RANK_FC);

% 断面リストごとに幅厚比を満たす断面だけに限定
flags = obj.standardAccessor_.validSectionFlagCell;
for idsList = 1:obj.nlist
  ids = find(is_target & idslist == idsList);
  if isempty(ids)
    continue
  end

  % リストの抽出
  sdimlist = secmgr.getDimension(idsList, idphase);
  F = secmgr.getIdSecList2F(idsList);
  isSN = secmgr.getIdSecList2isSN(idsList);
  n = size(sdimlist, 1);

  % 制限適用中は全フェーズの有効性フラグを参照
  isvalid = flags{idsList};

  % 断面種別と部材種別の組ごとに、その利用断面の行だけを更新する
  [conds, ~, ids2cond] = unique([stype(ids) rank(ids)], 'rows');
  for i = 1:size(conds, 1)
    stype_ = repmat(conds(i, 1), n, 1);
    rank_ = repmat(conds(i, 2), n, 1);
    conwt_ = calc_wtratio(sdimlist, F, (1:n)', stype_, rank_, rank_, ...
      isSN, options);
    isec_ = isec(ids(ids2cond == i));
    isvalid(isec_, :) = isvalid(isec_, :) & (conwt_ <= 0)';
  end
  flags{idsList} = isvalid;
end
obj.standardAccessor_.validSectionFlagCell = flags;

return
end
