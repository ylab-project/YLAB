function [options, values] = parseargs(options, varargin)
%parseargs - 実行時引数の解釈処理
%
%   [options, values] = parseargs(options, varargin) は、フラグ引数と
%   キー・値の組を解釈し、オプションCSVより引数を優先する。
%
%   入力引数:
%     options  - CommonOption オブジェクト
%     varargin - コマンドライン引数ペア
%
%   出力引数:
%     options - 解釈済みの CommonOption オブジェクト
%     values - オプションCSVと引数で明示された探索条件
%
%   備考:
%     フラグ引数:
%       '-pdf'        - PDF出力を有効化
%       '-nopdf'      - PDF出力を無効化
%       '-dev'        - 開発者モード（GUI強制）
%       '-nopreprocess' - 断面リスト事前処理を無効化
%       '-exportinterim' - GAの履歴から途中解だけを出力する
%       '-parallel', '-sequential' - 後の指定を優先する
%       '-alg:<名前>' - 最適化アルゴリズム指定。候補は
%                       CommonOption.algorithm の mustBeMember を参照

n = length(varargin);
tf = true(1,n);
values = struct;
% キーと値は一組で残し、値をフラグとして解釈しない。
i = 1;
while i <= n
  if strncmp(varargin{i}, '-alg:', 5)
    values.algorithm = char(extractAfter(varargin{i}, '-alg:'));
  else
    switch varargin{i}
      case '-exportinterim'
        options.do_export_interim = true;
      case '-nopdf'
        options.do_writeout_pdf = false;
      case '-pdf'
        options.do_writeout_pdf = true;
      case '-dev'
        options.developer_mode = true;
      case '-nopreprocess'
        options.do_preprocess_section_list = false;
      case {'-parallel', '-sequential'}
        values.do_parallel = strcmp(varargin{i}, '-parallel');
      otherwise
        i = i + 2;
        continue
    end
  end
  tf(i) = false;
  i = i + 1;
end
varargin = varargin(tf);

% 構文解析
p = inputParser;
p.PartialMatching = true;
addParameter(p, 'uimode', options.uimode);
addParameter(p, 'exemode', options.exemode);
addParameter(p, 'inputfile', options.inputfile);
addParameter(p, 'outputfile', options.outputfile);
addParameter(p, 'solutionfile', options.solutionfile);
addParameter(p, 'optionfile', options.optionfile);
addParameter(p, 'matfile', options.matfile);
addParameter(p, 'trial', options.idtrial_resume);
addParameter(p, 'phase', options.idphase_resume);
addParameter(p, 'iter', options.iter_resume);
names = PRM.ALL_OPT_LIMIT_NAMES;
for i = 1:numel(names)
  addParameter(p, names{i}, options.(names{i}));
end
addParameter(p, 'do_limit_girder_height_restore_step', ...
  options.do_limit_girder_height_restore_step);
addParameter(p, 'fusion_keep_ratio', options.fusion_keep_ratio);
addParameter(p, 'do_fusion_second_hd', options.do_fusion_second_hd);
addParameter(p, 'do_fusion_inherit_parent', ...
  options.do_fusion_inherit_parent);
addParameter(p, 'do_fusion_section_cache', ...
  options.do_fusion_section_cache);
addParameter(p, 'do_fusion_primitive_cache', ...
  options.do_fusion_primitive_cache);
addParameter(p, 'do_fusion_operation_screen', ...
  options.do_fusion_operation_screen);
addParameter(p, 'do_fusion_section_pruning', ...
  options.do_fusion_section_pruning);
addParameter(p, 'lsfr_diagnostic_file', options.lsfr_diagnostic_file);
addParameter(p, 'numworkers', options.num_workers);
parse(p,varargin{:});

% UIモードの決定（文字列 -> 数値ID変換）
raw_uimode = p.Results.uimode;
if isnumeric(raw_uimode)
  options.uimode = raw_uimode;
elseif strcmpi(raw_uimode, 'GUI')
  options.uimode = PRM.UIMODE_GUI;
else
  options.uimode = PRM.UIMODE_CUI;
end

% -devフラグの優先（developer_mode=trueならGUIモード）
if options.developer_mode
  options.uimode = PRM.UIMODE_GUI;
end

options.exemode = p.Results.exemode;
options.inputfile = p.Results.inputfile;
options.outputfile = p.Results.outputfile;
options.solutionfile = p.Results.solutionfile;
options.optionfile = p.Results.optionfile;
options.matfile = p.Results.matfile;
options.lsfr_diagnostic_file = p.Results.lsfr_diagnostic_file;
options.num_workers = p.Results.numworkers;
options.idtrial_resume = numeric_value(p.Results.trial);
options.idphase_resume = numeric_value(p.Results.phase);
options.iter_resume = numeric_value(p.Results.iter);
for i = 1:numel(names)
  name = names{i};
  if ismember(name, p.UsingDefaults)
    continue
  end
  raw = p.Results.(name);
  if isempty(raw) || (isStringScalar(raw) && strlength(raw) == 0)
    continue
  end
  value = numeric_value(raw);
  if (ischar(raw) || isstring(raw)) && isscalar(value) && isnan(value)
    throw_err('Input', 'InvalidOptionValue', name, raw);
  end
  if strcmp(name, 'maxiter') && isequal(value, inf)
    continue
  end
  values.(name) = value;
end

options.fusion_keep_ratio = numeric_value(p.Results.fusion_keep_ratio);

options.do_limit_girder_height_restore_step = ...
  p.Results.do_limit_girder_height_restore_step;
options.do_fusion_second_hd = p.Results.do_fusion_second_hd;
options.do_fusion_inherit_parent = p.Results.do_fusion_inherit_parent;
options.do_fusion_section_cache = p.Results.do_fusion_section_cache;
options.do_fusion_primitive_cache = p.Results.do_fusion_primitive_cache;
options.do_fusion_operation_screen = p.Results.do_fusion_operation_screen;
options.do_fusion_section_pruning = p.Results.do_fusion_section_pruning;

file_values = struct;
if ~isempty(options.optionfile)
  [options, file_values] = setFromOptionfile(options);
end
options = apply_optimization_options(options, values);
% 入力CSVの読込後に再適用するため、引数にない項目だけを補う。
fields = fieldnames(file_values);
for i = 1:numel(fields)
  key = fields{i};
  if ~isfield(values, key)
    values.(key) = file_values.(key);
  end
end

return
end

function value = numeric_value(value)
%numeric_value - 配布版から渡される文字列を数値に変換する
%
%   value = numeric_value(value) は、数値の引数はそのまま返す。
%
%   入力引数:
%     value - 数値、文字配列または文字列
%
%   出力引数:
%     value - 変換後の数値

if ischar(value) || isstring(value)
  value = str2double(value);
end

return
end
