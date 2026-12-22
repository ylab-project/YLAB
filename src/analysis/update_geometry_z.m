function [zcoord, nodez, story, floor] = update_geometry_z(secdim, ...
  baseline, node, story, floor, section, member, options)
%update_geometry_z - 断面に対応するZ座標と構造階高を求める
%
%   [zcoord, nodez, story, floor] = update_geometry_z(secdim, ...
%     baseline, node, story, floor, section, member, options) は、
%   確定した梁のレベルと評価断面から構造階高と節点のZ座標を求める。
%
%   入力引数:
%     secdim   - 評価する断面寸法 [nsec×7] (mm)
%     baseline - 基準線データ
%     node     - 節点データ
%     story    - 層データ
%     floor    - 階データ
%     section  - 断面データ
%     member   - 部材データ
%     options  - 解析オプション
%
%   出力引数:
%     zcoord - 基準線のZ座標 (mm)
%     nodez  - 節点のZ座標 (mm)
%     story  - 基準高さから梁心までの差を更新した層データ
%     floor  - 構造階高を更新した階データ

% 計算の準備
stype = section.property.type;

% ID変換
idmg2st = member.girder.idstory;
idmg2s = section.girder.idsec(member.girder.idsecg);
idmg2type = member.girder.type;

% 構造階高の更新
% 自動計算しない場合は、入力した構造階高から求めた読込時の値を使う。
if options.do_autoupdate_floor_height
  [floor.height, story.delta_height] = calc_floor_height(secdim, ...
    story, floor, idmg2st, idmg2s, stype, member.girder.level, idmg2type);
end
[zcoord, ~, idz_coord] = calc_story_zcoord(floor, story, baseline, ...
  options.gl_to_first_floor_height);
nodez = update_zcoord(zcoord, idz_coord, node);

return
end

