function [xvar, stvals] = prepare_ga_variables(com, options)
%prepare_ga_variables - 固定値と有効断面を反映したGAの初期値を作る
%
%   [xvar, stvals] = prepare_ga_variables(com, options) は、
%   候補が1個の変数を確定し、元の変数番号を保つ。
%
%   入力引数:
%     com - 架構と断面の共通データ
%     options - 探索条件と初期値
%
%   出力引数:
%     xvar - 全変数の初期値 [1×nxvar]
%     stvals - 変数別の候補列 {nxvar×1}。初期解評価では空

secmgr = com.secmgr;
variable = com.design.variable;
xvar = options.x0(:)';
isvar = variable.isvar(:);
xvar(~isvar) = variable.value(~isvar);
stvals = {};
if options.maxiter == 0
  return
end

vtype = secmgr.idvar2vtype(:);
isvar = isvar & ismember(vtype, PRM.VTYPE_SET_NEIGHBOR);
stvals = secmgr.getStandardValues(xvar, isvar);
for iv = reshape(find(isvar), 1, [])
  if isempty(stvals{iv})
    ids = find(any(secmgr.idsec2var == iv, 2));
    throw_err('Input', 'EmptyList', variable.name{iv}, vtype(iv), ...
      secmgr.lb(iv), secmgr.ub(iv), mat2str(ids'));
  end
  if isscalar(stvals{iv})
    xvar(iv) = stvals{iv};
  end
end

return
end
