function [floor_height, story_delta_height] = calc_floor_height( ...
  secdim, story, floor, idmg2st, idmg2s, stype, girder_level, girder_type)
%calc_floor_height - 各層の梁せいと梁レベルから構造階高を計算する
%
%   [floor_height, story_delta_height] = calc_floor_height(secdim, ...
%     story, floor, idmg2st, idmg2s, stype, girder_level, girder_type)
%   は、梁心の平均高さを求め、直接入力のある層では指定値を優先する。
%
%   入力引数:
%     secdim - 断面寸法 [nsec×ncol] (mm)
%     story - 層ごとの直接入力値
%     floor - 階ごとの基準階高
%     idmg2st - 梁の層番号 [nmeg×1]
%     idmg2s - 梁の統一断面番号 [nmeg×1]
%     stype - 全断面の断面タイプ [nsec×1]
%     girder_level - 梁のレベル調整値 [nmeg×1] (mm)
%     girder_type - 梁の分割種別 [nmeg×1]
%
%   出力引数:
%     floor_height - 構造階高 [nfl×1] (mm)
%     story_delta_height - 各層の基準高さから梁心までの差 [nstory×1] (mm)

% 柱頭のフェイス位置と同じ鉛直方向の梁せいを使う。
Hg = calc_girder_section_depth(secdim, stype(idmg2s), idmg2s);
nstory = size(floor, 1) + 1;

% Kブレース右側分割梁は構造階高の平均対象から除外する。
is_floor_height_girder = girder_type ~= PRM.GIRDER_FOR_KBRACE2;
story_delta_height = zeros(nstory, 1);
for ist = 1:nstory
  istarget = idmg2st == ist & is_floor_height_girder;
  if any(istarget)
    story_delta_height(ist) = mean(girder_level(istarget) ...
      - Hg(istarget)/2);
  end
end

is_direct = ~isnan(story.diff_height_direct);
story_delta_height(is_direct) = story.diff_height_direct(is_direct);
floor_height = floor.standard_height + story_delta_height(2:end) ...
  - story_delta_height(1:end-1);

return
end
