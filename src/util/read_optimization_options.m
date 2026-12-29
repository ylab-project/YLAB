function values = read_optimization_options(data, flags)
%read_optimization_options - CSVで明示した探索条件だけを読み取る
%
%   values = read_optimization_options(data, flags) は入力CSVと
%   オプションCSVで異なる並列指定を論理値に変換する。
%
%   入力引数:
%     data - キーと値のセル配列
%     flags - 並列・逐次を表す文字の組（YNまたはTF）
%
%   出力引数:
%     values - 指定された項目の構造体

values = struct;
for i = 1:size(data, 1)
  if isempty(data{i, 1}) || isa(data{i, 1}, 'missing')
    continue
  end
  key = char(string(data{i, 1}));
  if size(data, 2) < 2 || isempty(data{i, 2}) || isa(data{i, 2}, 'missing')
    continue
  end
  value = strtrim(string(data{i, 2}));
  if ismissing(value) || strlength(value) == 0
    continue
  end
  switch key
    case 'algorithm'
      values.algorithm = char(value);
    case 'do_parallel'
      if ~any(value == string({flags(1), flags(2)}))
        throw_err('Input', 'InvalidOptionValue', key, value);
      end
      values.do_parallel = value == flags(1);
    case 'iter_set'
      if size(data, 2) < 3 || isempty(data{i, 3}) || ...
          isa(data{i, 3}, 'missing') || ismissing(string(data{i, 3}))
        throw_err('Input', 'InvalidOptions', ...
          sprintf('iter_set=%s の終端がありません', value));
      end
      first = str2double(value);
      last = str2double(string(data{i, 3}));
      bounds = [first last];
      if ~isreal(bounds) || ~all(isfinite(bounds)) || first < 1 ...
          || last < first || any(fix(bounds) ~= bounds)
        throw_err('Input', 'InvalidOptionValue', key, ...
          sprintf('%s,%s', value, string(data{i, 3})));
      end
      values.iter_set = first:last;
    case PRM.OPT_LIMIT_NAMES
      if strcmp(key, 'maxiter') && strcmpi(value, 'Inf')
        continue
      end
      values.(key) = str2double(value);
      if isnan(values.(key))
        throw_err('Input', 'InvalidOptionValue', key, value);
      end
  end
end

return
end
