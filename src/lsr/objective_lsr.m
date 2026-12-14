function [fval, fdetail, cost] = objective_lsr(secdim, secmgr, ...
  steel_cost, section, A)
%objective_lsr - 入力部材に基づく鉄骨コストを目的関数として返す
%
%   [fval, fdetail, cost] = objective_lsr(secdim, secmgr, ...
%     steel_cost, section, A) は、解析用分割に依存しない積算値を計算する。
%
%   入力引数:
%     secdim     - 設計変数に対応する断面寸法 [nsec×7]
%     secmgr     - 断面管理オブジェクト
%     steel_cost - parse_steel_costで確定した積算用固定入力
%     section    - 柱断面と柱脚断面
%     A          - 計算済み断面積 [nsec×1] (mm²)、省略・空なら計算
%
%   出力引数:
%     fval    - 総コスト [スカラ]
%     fdetail - 重量・コストの内訳
%       weight, cost                 - 全体の重量とコスト
%       weight_girder, cost_girder   - 梁の重量とコスト
%       weight_column, cost_column   - 柱の重量とコスト
%       weight_sublist, cost_sublist - 断面リスト別 [nsub×1]
%     cost    - 入力部材ごとの積算結果（column, girder, brace, hbrace）
%       idsec, idmat, A, lm, weight, cost - 各 [n×1]
%       column.joint_top, column.joint_bottom - 柱頭・柱脚の仕口長 (mm)
%
%   備考:
%     - 断面は呼び出し元が設計変数に対応させて渡す。設計変数だけを渡す
%       呼び出し元は objective_lsr_xvar を使う。

if nargin < 5 || isempty(A)
  sprop = calc_secprop(secdim, secmgr.idsec2stype, [], secmgr, section);
  A = sprop.A;
end
lm = calc_steel_cost_length(secdim, secmgr, steel_cost, section);
ids2slist = SectionManager.getSectionListMapping(secdim);
cf = secmgr.getSectionCostFactor(ids2slist);
cc = secmgr.propertyCalculator.getSectionCostConstant(ids2slist);
names = {'girder', 'column', 'brace', 'hbrace'};
mass = calc_steel_unit_mass(A, secmgr.idsec2stype);
fval = 0;
% 固定コストは入力部材の各区間に一度だけ計上する。
% 通し指定による帳票集約と解析用の追加分割は計上数を変えない。
if nargout >= 2
  if nargout >= 3
    idsec2mat = secmgr.propertyCalculator.extractSectionMaterialId( ...
      ids2slist);
  end
  fdetail.weight = 0;
  fdetail.weight_sublist = zeros(secmgr.getNumSectionSubList, 1);
  fdetail.cost_sublist = zeros(secmgr.getNumSectionSubList, 1);
  idsub = zeros(size(secdim, 1), 1);
  for i = 1:secmgr.secList.nlist
    ids = ids2slist(:, 1) == i;
    idsub(ids) = secmgr.secList.idsublist{i}(ids2slist(ids, 2));
  end
end
for i = 1:numel(names)
  name = names{i};
  idsec = steel_cost.(name).idsec;
  weight = mass(idsec) .* lm.(name);
  value = cf(idsec) .* weight + cc(idsec);
  fval = fval + sum(value);
  if nargout >= 2
    fdetail.weight = fdetail.weight + sum(weight);
    if strcmp(name, 'girder') || strcmp(name, 'column')
      fdetail.(['weight_' name]) = sum(weight);
      fdetail.(['cost_' name]) = sum(value);
    end
    % 断面リストに属する部材を集計し、未使用のリストは0で残す。
    ids = idsub(idsec) > 0;
    fdetail.weight_sublist = fdetail.weight_sublist + accumarray( ...
      idsub(idsec(ids), 1), weight(ids, 1), size(fdetail.weight_sublist));
    fdetail.cost_sublist = fdetail.cost_sublist + accumarray( ...
      idsub(idsec(ids), 1), value(ids, 1), size(fdetail.cost_sublist));
  end
  if nargout >= 3
    Am = A(idsec);
    Am(secmgr.idsec2stype(idsec) == PRM.RCRS) = 0;
    part = struct('idsec', idsec, 'idmat', zeros(size(idsec)), ...
      'A', Am, 'lm', lm.(name), 'weight', weight, 'cost', value);
    % 材料番号は断面リストに属する鋼材だけに設定する。
    ids = secmgr.idsec2stype(idsec) ~= PRM.RCRS & idsub(idsec) > 0;
    part.idmat(ids) = idsec2mat(idsec(ids));
    ids = ids | secmgr.idsec2stype(idsec) == PRM.SECPROP_DIRECT;
    part.idsec(~ids) = 0;
    part.weight(~ids) = 0;
    cost.(name) = part;
  end
end
if nargout >= 2
  fdetail.cost = fval;
end
if nargout >= 3
  cost.column.joint_top = calc_joint_length( ...
    steel_cost.column.joint_top, secdim, secmgr.idsec2stype);
  cost.column.joint_bottom = calc_joint_length( ...
    steel_cost.column.joint_bottom, secdim, secmgr.idsec2stype);
end

return
end

function lm = calc_joint_length(joint, secdim, stype)
%calc_joint_length - 固定した接続梁から柱の仕口長を計算する
%
%   lm = calc_joint_length(joint, secdim, stype) は、SS7積算マニュアル
%   4.4.1に基づき、梁の上下面間の鉛直距離を柱軸方向へ投影する。
%
%   入力引数:
%     joint - 接続梁と標準系の投影係数
%     secdim - 候補断面寸法
%     stype - 断面種別
%
%   出力引数:
%     lm - 柱端の仕口長 (mm)

H = zeros(size(secdim, 1) + 1, 1);
ids = find(stype == PRM.WFS);
H(ids + 1) = secdim(ids, 1);
depth = reshape(H(joint.idsec + 1), size(joint.idsec)) ...
  .* joint.girder_projection;
top = joint.level;
bottom = joint.level - depth;
top(joint.idsec == 0) = -inf;
bottom(joint.idsec == 0) = inf;
lm = (max(top, [], 2) - min(bottom, [], 2)) .* joint.column_projection;
lm(~any(joint.idsec, 2)) = 0;

return
end
