function [zcoord, zcoord_standard, idz_coord] = calc_story_zcoord(...
  floor, story, baseline, gl_to_first_floor_height)
%calc_story_zcoord - GL基準の標準階高座標と構造心座標を計算
%
%   [zcoord, zcoord_standard, idz_coord] = calc_story_zcoord(
%     floor, story, baseline, gl_to_first_floor_height) は、
%   標準階高の累積座標 zcoord_standard と、梁心との差を考慮した
%   構造心座標 zcoord をGL基準で計算する。
%
%   入力引数:
%     floor    - 階データ
%     story    - 層データ（delta_height は基準高さから梁心までの差）
%     baseline - 基準線データ
%     gl_to_first_floor_height - 最下層のGLからの高さ (mm)
%
%   出力引数:
%     zcoord          - 各層の構造心Z座標 [nz×1] (mm)
%     zcoord_standard - 各層の標準階高によるZ座標 [nz×1] (mm)
%     idz_coord       - 座標を求めた層番号 [(nfl+1)×1]

% 階は下から順に並び、層は最下層の1つだけ多い。
idz_coord = [1; floor.idz];
nz = size(baseline.z, 1);
zcoord_standard = zeros(nz, 1);
zcoord_standard(idz_coord) = gl_to_first_floor_height ...
  + calculate_coord(floor.standard_height);

zcoord = zeros(nz, 1);
zcoord(idz_coord) = zcoord_standard(idz_coord) ...
  + story.delta_height([1; floor.idstory]);

return
end
