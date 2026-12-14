function slr = genslr(member_girder)
%genslr - H形鋼梁の保有耐力横補剛の検討条件を取り出す
%
%   slr = genslr(member_girder) は、解析用H形鋼梁の順に行を返す。
%
%   入力引数:
%     member_girder - 全梁の部材情報
%
%   出力引数:
%     slr - 左右端の検討対象と横補剛間隔

ids = member_girder.section_type == PRM.WFS;
slr.istarget = member_girder.slr_is_target(ids, :);
slr.lb = member_girder.slr_lb(ids, :);
slr.lbmax = member_girder.slr_lbmax(ids);

return
end
