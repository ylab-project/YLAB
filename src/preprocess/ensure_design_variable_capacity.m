function design_variable = ensure_design_variable_capacity( ...
  design_variable, minRows)
%ensure_design_variable_capacity - 設計変数テーブルの容量を確保する
%
%   design_variable = ensure_design_variable_capacity( ...
%     design_variable, minRows) は、設計変数テーブルの行数が minRows に
%   満たない場合に、未使用の行を末尾へ追加する。
%
%   入力引数:
%     design_variable - 設計変数テーブル
%     minRows         - 必要な行数
%
%   出力引数:
%     design_variable - 容量を確保した設計変数テーブル。追加した行は
%                       可変指定・下限値・上限値がNaN

ncur = height(design_variable);
if minRows <= ncur
  return
end

nadd = max(PRM.MAX_NVAR, minRows - ncur);
name = repmat({''}, nadd, 1);
isvar = nan(nadd, 1);
value = zeros(nadd, 1);
idvar = zeros(nadd, 1);
lb = nan(nadd, 1);
ub = nan(nadd, 1);
rows = table(name, isvar, value, idvar, lb, ub);
design_variable = [design_variable; rows];

return
end
