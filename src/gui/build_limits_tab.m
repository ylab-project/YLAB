function h = build_limits_tab(parent, options)
%build_limits_tab - 探索上限とGA専用の設定欄を作る
%
%   h = build_limits_tab(parent, options) は未指定を空欄で示す。
%
%   入力引数:
%     parent - 配置先のタブグループ
%     options - 初期設定のCommonOption
%
%   出力引数:
%     h - 画面の表示と数値欄のハンドル

tab = uitab(parent, 'Title', '終了条件');
gl = uigridlayout(tab, [8, 2]);
gl.RowHeight = {30, 30, 30, 30, 30, 30, 30, '1x'};
gl.ColumnWidth = {175, '1x'};
h = struct;
labels = struct('maxphase', '最大フェーズ数', 'maxiter', ...
  '最大反復数（各フェーズ）', 'maxtime', '時間上限（秒／試行）', ...
  'population_size_in_GA', '集団サイズ', 'max_stall_generations_in_GA', ...
  '停滞世代数', 'function_tolerance_in_GA', '収束許容差');
for k = 1:numel(PRM.ALL_OPT_LIMIT_NAMES)
  name = PRM.ALL_OPT_LIMIT_NAMES{k};
  label = uilabel(gl, 'Text', labels.(name));
  field = uieditfield(gl, 'numeric', 'AllowEmpty', 'on', 'Value', []);
  if strcmp(name, 'maxiter')
    h.lbl_maxiter = label;
    field.Limits = [0 Inf];
  end
  if ~isempty(options.(name)) && isfinite(options.(name))
    field.Value = options.(name);
  end
  h.(['sef_' name]) = field;
end
uilabel(gl, 'Text', '試行範囲');
h.lbl_trials = uilabel(gl, 'Text', sprintf('%d ～ %d', ...
  options.iter_set(1), options.iter_set(end)));

return
end
