function [ga_history, options] = load_ga_history(com, options)
%load_ga_history - モデルと候補番号を照合する
%
%   [ga_history, options] = load_ga_history(com, options) は、
%   再開と途中解出力の前にモデルと各フェーズの候補列を照合する。
%
%   入力引数:
%     com, options - 架構と計算条件
%
%   出力引数:
%     ga_history - 初期化または照合したGAの履歴。trialsは
%                  {フェーズ, 試行}、stvalsはフェーズ別の候補列
%     options - 再開元から省略した探索条件を引き継いだ計算条件

ga_history.format = 'GA-3';
ga_history.version = options.version;
ga_history.matlab = version;
[fid, message] = fopen(options.inputfile, 'rb');
if fid < 0
  throw_err('IO', 'FileNotFound', '入力CSV', sprintf('%s: %s', ...
    options.inputfile, message));
end
cleanup = onCleanup(@() fclose(fid));
ga_history.input = fread(fid, inf, '*uint8');
ga_history.section = com.sectionList.list;
ga_history.phase = get_optimization_phases(com, options);
ga_history.xvar0 = options.x0;
ga_history.iter_set = options.iter_set;
inherit = [{'maxiter'}, PRM.GA_OPTION_NAMES];
ga_history.options = get_conditions(options, inherit);
ga_history.stvals = {};
ga_history.trials = {};
if isempty(options.matfile)
  return
end

file = options.matfile;
if ~isfile(file)
  throw_err('IO', 'FileNotFound', 'GA履歴', file);
end
m = matfile(file);
if ~ismember('ga_history', who(m))
  throw_err('Input', 'InvalidOptions', ...
    sprintf('GAの履歴を指定してください（%s）。', file));
end
previous = read_ga_history(m);
if isempty(previous) || ~all(isfield(previous, {'version', 'matlab', ...
    'options', 'xvar0'})) || ~isstruct(previous.options)
  throw_err('Input', 'InvalidOptions', 'GA履歴の形式が一致しません。');
end
fields = {'input', 'section', 'iter_set'};
labels = {'入力CSV', '断面リスト', '試行範囲'};
for k = 1:numel(fields)
  name = fields{k};
  if ~isfield(previous, name) || ~isequaln(previous.(name), ...
      ga_history.(name))
    throw_err('Input', 'GaHistoryMismatch', labels{k});
  end
end
same_version = isequal(previous.version, ga_history.version) ...
  && strcmp(previous.matlab, ga_history.matlab);
names = fieldnames(ga_history.options);
for k = 1:numel(names)
  name = names{k};
  current = ga_history.options.(name);
  if isfield(previous.options, name)
    saved = previous.options.(name);
  elseif ~same_version && ismember(name, PRM.GA_OPTION_NAMES)
    % 版が違う履歴にないGA専用項目だけを未指定として扱う。
    saved = [];
  else
    throw_err('Input', 'InvalidOptions', ...
      sprintf('GA履歴に%sがありません。', name));
  end
  if ismember(name, inherit) && (isempty(current) || isinf(current))
    options.(name) = saved;
    ga_history.options.(name) = saved;
  elseif ~isequaln(current, saved)
    throw_err('Input', 'GaHistoryMismatch', name);
  end
end
if ~same_version
  fprintf('GA 履歴と版が異なるため保存候補を再評価します。\n');
end
% 旧形式の初期値は固定値と単一候補を反映済みなので同じ条件で比べる。
if strcmp(previous.format, 'GA-2')
  current = set_optimization_phase(com, options, previous.phase);
  xvar0 = prepare_ga_variables(com, current);
else
  xvar0 = options.x0;
end
if ~isequaln(previous.xvar0, xvar0)
  throw_err('Input', 'GaHistoryMismatch', '初期解');
end
if isequal(previous.phase, 999)
  if isfinite(options.maxphase)
    fprintf(['GA 旧形式の履歴は全候補を使う1フェーズで探索します。' ...
      'maxphaseの指定は使いません。\n']);
  end
elseif isinf(options.maxphase)
  options.maxphase = numel(previous.phase);
elseif ~isequal(previous.phase, ga_history.phase)
  throw_err('Input', 'GaHistoryMismatch', 'maxphase');
end
ga_history.phase = previous.phase;
ga_history.stvals = previous.stvals;

% 列は試行範囲内の順番、行はフェーズの実行順。途中で時間上限に
% 達した試行の後に、別の試行の記録が続くことがある。
[np, nt] = size(previous.trials);
if np > numel(ga_history.phase) || nt > numel(options.iter_set)
  throw_err('Input', 'InvalidOptions', 'GA履歴の試行範囲が不正です。');
end
for k = 1:nt
  for p = 1:np
    t = previous.trials{p, k};
    if isempty(t)
      continue
    end
    if t.idtrial ~= options.iter_set(k)
      throw_err('Input', 'InvalidOptions', 'GA履歴の試行順が不正です。');
    end
    current = set_optimization_phase(com, options, ga_history.phase(p));
    current.x0 = t.xvar0;
    [xvar0, stvals] = prepare_ga_variables(com, current);
    if ~isequaln(xvar0, t.xvar0) || ~isequaln(stvals, ga_history.stvals{p})
      throw_err('Input', 'GaHistoryMismatch', '候補値の対応');
    end
    if ~same_version
      % 後続の試行を再開するときも旧版の評価値を使わない。
      t.part = [];
      t.calls = cell(0, 3);
    end
    ga_history.trials{p, k} = t;
  end
end

return
end

function values = get_conditions(options, inherit)
%get_conditions - GAの評価と探索に使う条件を取り出す
%
%   values = get_conditions(options, inherit) は、断面選定、解析、
%   積算、制約の条件と、再開時に引き継ぐ上限だけを照合対象にする。
%
%   入力引数:
%     options - 計算条件
%     inherit - 再開時に指定を省略できる探索条件の名前
%
%   出力引数:
%     values - 照合する条件の構造体

% CommonOptionに他の探索方式や表示用の項目を加えても、過去の履歴に
% それらを要求しない。評価条件を加えるときは旧版での扱いも決める。
names = [{'num_basement_floor', 'num_penthouse_floor', ...
  'gl_to_first_floor_height', 'do_preprocess_section_list', ...
  'do_limit_wtratio_section', 'do_limit_slr_section', ...
  'do_limit_jbs_section', 'jbs_mu_formula', 'jbs_alpha_type', ...
  'design_route', 'consider_self_weight', ...
  'self_weight_extra_factor_girder', 'self_weight_extra_factor_column', ...
  'steel_cost_weight_extra_factor_girder', ...
  'steel_cost_weight_extra_factor_column', ...
  'consider_finishing_material', 'finishing_material_s_column', ...
  'finishing_material_s_girder', 'finishing_material_rc_column', ...
  'finishing_material_rc_girder', 'do_autoupdate_floor_height', ...
  'do_autoupdate_structural_span', 'consider_rigid_zone', ...
  'consider_shear_deformation', 'consider_rigid_zone_cmq', ...
  'girder_horizontal_stiffness_type', ...
  'consider_lateral_torsional_buckling', ...
  'consider_column_buckling_length_factor', ...
  'column_member_length_type', 'brace_share_threshold', ...
  'consider_girder_scallop', 'girder_scallop_size', ...
  'consider_foundation_uplift', 'consider_allowable_stress_at_face', ...
  'consider_SNH_WTRATIO', 'consider_composite_slab_effect_s', ...
  'composite_slab_coefficient_s', 'consider_composite_slab_effect_rc', ...
  'composite_slab_coefficient_rc', 'rc_shear_area_type', ...
  'rc_axial_area_type', 'position_brace_foundation_girder', ...
  'position_brace_foundation', 'consider_web_at_girder_center', ...
  'consider_web_at_girder_end', 'consider_web_at_column', ...
  's_girder_axial_design', 'coptions', 'reqHgap', 'dmax', 'tolHgap', ...
  'tolBgap', 'tolDgap', 'tolMaxDgap', 'tau'}, inherit];
for k = 1:numel(names)
  name = names{k};
  values.(name) = options.(name);
end

return
end
