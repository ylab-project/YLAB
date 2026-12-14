function idm2n = get_cgsr_member_nodes(member)
%get_cgsr_member_nodes - 柱梁耐力比に用いる部材端の節点番号を取得
%
%   idm2n = get_cgsr_member_nodes(member) は、鉛直面内でピン接合する
%   梁端だけを節点ごとの耐力の集計から除く。
%
%   入力引数:
%     member - 部材情報
%
%   出力引数:
%     idm2n - 部材両端の節点番号 [nme×2]（集計しない端は0）

idm2n = [member.property.idnode1 member.property.idnode2];
for iend = 1:2
  ispin = member.girder.joint(:,iend) == PRM.PIN;
  idm2n(member.girder.idme(ispin),iend) = 0;
end

return
end
