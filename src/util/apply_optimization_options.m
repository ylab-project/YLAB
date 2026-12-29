function options = apply_optimization_options(options, values)
%apply_optimization_options - 指定のある探索条件を上書きする
%
%   options = apply_optimization_options(options, values) は、
%   CSV、引数、画面の指定を同じ規則で検証して反映する。
%
%   入力引数:
%     options - 下位の指定を反映した計算条件
%     values - 上位で指定した項目の構造体
%
%   出力引数:
%     options - 指定の優先順位を反映した計算条件

names = fieldnames(values);
for i = 1:numel(names)
  name = names{i};
  value = values.(name);
  switch name
    case 'algorithm'
      if ~ismember(value, {'LSR', 'LSFR', 'LSR_LSFR', 'GA'})
        throw_err('Input', 'InvalidOptionValue', name, value);
      end
    case PRM.ALL_OPT_LIMIT_NAMES
      valid = isscalar(value) && isreal(value) && isfinite(value);
      if valid
        switch name
          case 'maxtime'
            valid = value > 0;
          case 'function_tolerance_in_GA'
            valid = value >= 0;
          case 'maxiter'
            valid = value >= 0 && value == fix(value);
          otherwise
            valid = value > 0 && value == fix(value);
        end
      end
      if ~valid
        throw_err('Input', 'InvalidOptionValue', name, mat2str(value));
      end
  end
  options.(name) = value;
end

return
end
