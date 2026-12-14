function joint = get_girder_end_joint(girder)
%get_girder_end_joint - 分割前の梁の鉛直面内の結合状態を取得
%
%   joint = get_girder_end_joint(girder) は、K形ブレースのために
%   分割した梁の両方に元の梁の左右端の結合状態を返す。
%
%   入力引数:
%     girder - 梁の部材情報
%
%   出力引数:
%     joint - 元の梁の左右端の回転剛性 [nmg×2] (N.mm/rad)

joint = girder.joint(:,1:2);
ig1 = find(girder.type == PRM.GIRDER_FOR_KBRACE1);
ig2 = girder.idsplit(ig1);
joint(ig1,2) = joint(ig2,2);
joint(ig2,1) = joint(ig1,1);

return
end
