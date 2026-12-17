function [brbsec, repbrbs, id] = findNearestSectionBrb(obj, xvar, ...
  idslist, options)
%findNearestSectionBrb - 候補架構で指定リストのBRB製品を取得する
%
%   [brbsec, repbrbs, id] = findNearestSectionBrb(obj, xvar,
%   idslist, options) は、候補の柱・梁断面を確定して製品を選ぶ。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     xvar - 設計変数（行または列ベクトル）
%     idslist - 対象のBRB断面リスト番号
%     options - 座屈長さと断面選定の設定
%
%   出力引数:
%     brbsec - BRB断面の製品寸法 [nbrbs×4]（対象リスト外は0）
%     repbrbs - 代表断面の製品寸法 [nrepbrbs×4]
%     id - 製品のリスト番号と行番号

secdim = obj.findNearestSection(xvar, options);
mapper = obj.idMapper_;
rows = secdim(mapper.idsec2shape == PRM.BRB, :);
rows(mapper.idbrbs2slist ~= idslist, :) = 0;
brbsec = rows(:, 1:4);
repbrbs = brbsec(mapper.idrepbrbs2brbs, :);
id.slist = rows(:, PRM.MAPPED_SECDIM_SLIST);
id.section = rows(:, PRM.MAPPED_SECDIM_SECTION);

return
end
