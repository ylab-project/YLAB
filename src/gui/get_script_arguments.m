function args = get_script_arguments(options)
%get_script_arguments - 画面から生成するmファイルとバッチの引数を作る
%
%   args = get_script_arguments(options) は、計算方式に対応する
%   フラグと明示された値だけを出力する。
%
%   入力引数:
%     options - 画面で確定した計算条件
%
%   出力引数:
%     args - 名称と値のセル配列。値なしのフラグは第2列が空

args = {['-alg:' options.algorithm], []};
args(2, :) = {'numworkers', char(string(options.num_workers))};
if options.do_parallel
  args(end+1, :) = {'-parallel', []};
else
  args(end+1, :) = {'-sequential', []};
end
if options.do_writeout_pdf
  args(end+1, :) = {'-pdf', []};
else
  args(end+1, :) = {'-nopdf', []};
end
if ~options.do_preprocess_section_list
  args(end+1, :) = {'-nopreprocess', []};
end
if ~isempty(options.optionfile)
  args(end+1, :) = {'optionfile', options.optionfile};
end
if ~isempty(options.solutionfile)
  args(end+1, :) = {'solutionfile', options.solutionfile};
end
if ~strcmp(options.exemode, 'OPT')
  return
end

ga = strcmp(options.algorithm, 'GA');
if ~isempty(options.matfile)
  args(end+1, :) = {'matfile', options.matfile};
  if ~ga
    args(end+1:end+3, :) = {'trial', options.idtrial_resume; ...
      'phase', options.idphase_resume; 'iter', options.iter_resume};
  end
end
if isfinite(options.maxiter)
  args(end+1, :) = {'maxiter', options.maxiter};
end
if isfinite(options.maxphase)
  args(end+1, :) = {'maxphase', options.maxphase};
end
if (ga || strcmp(options.algorithm, 'LSFR')) && ~isempty(options.maxtime)
  args(end+1, :) = {'maxtime', options.maxtime};
end
if ga
  for k = 1:numel(PRM.GA_OPTION_NAMES)
    name = PRM.GA_OPTION_NAMES{k};
    if ~isempty(options.(name))
      args(end+1, :) = {name, options.(name)}; %#ok<AGROW>
    end
  end
end

return
end
