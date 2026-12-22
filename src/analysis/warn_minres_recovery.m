function warn_minres_recovery(recovery)
%warn_minres_recovery - MINRESで復旧した荷重ケースを警告する
%
%   warn_minres_recovery(recovery) は、復旧した荷重ケース、架構解析の
%   反復回、切替理由と最大の相対残差を1件の警告にまとめる。
%
%   入力引数:
%     recovery - eqsoln が記録した復旧結果（復旧がなければ空）
%
%   出力引数:
%     なし

if isempty(recovery)
  return
end

rows = cell(1,numel(recovery));
for i = 1:numel(recovery)
  rows{i} = sprintf('%s 反復回%d（%s）', recovery(i).name, ...
    recovery(i).iter, recovery(i).reason);
end
throw_warn('Analysis', 'MinresRecovered', max([recovery.relres]), ...
  strjoin(rows, '、'));

return
end
