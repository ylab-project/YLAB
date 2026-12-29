function h = build_history_tab(parent, options)
%build_history_tab - 履歴の選択、再開位置と途中解の操作欄を作る
%
%   h = build_history_tab(parent, options) は、履歴を選択するまで
%   再開位置の編集と途中解の出力を無効にする。
%
%   入力引数:
%     parent - タブグループ
%     options - 初期設定
%
%   出力引数:
%     h - 操作欄のハンドル

tab = uitab(parent, 'Title', '履歴');
gl = uigridlayout(tab, [5, 4]);
gl.RowHeight = {30, 20, 30, 30, 30};
gl.ColumnWidth = {120, '1x', 60, 40};

h = struct();

% History File
lbl = uilabel(gl, 'Text', 'History (.mat):', 'FontWeight', 'bold');
lbl.Layout.Row = 1; lbl.Layout.Column = 1;

h.edt_matfile = uieditfield(gl, 'text', 'Value', options.matfile);
h.edt_matfile.Layout.Row = 1; h.edt_matfile.Layout.Column = 2;

h.btn_browse = uibutton(gl, 'Text', '...');
h.btn_browse.Layout.Row = 1; h.btn_browse.Layout.Column = 3;

% Info Label
h.lbl_info = uilabel(gl, 'Text', '履歴を選択してください。', ...
  'FontColor', [0.5 0.5 0.5]);
h.lbl_info.Layout.Row = 2; h.lbl_info.Layout.Column = [2 4];

% Resume Settings
lbl = uilabel(gl, 'Text', 'Resume Trial:');
lbl.Layout.Row = 3; lbl.Layout.Column = 1;

h.dd_res_trial = uidropdown(gl, 'Items', {'-'}, 'Enable', 'off');
h.dd_res_trial.Layout.Row = 3; h.dd_res_trial.Layout.Column = 2;

lbl = uilabel(gl, 'Text', 'Resume Phase:');
lbl.Layout.Row = 4; lbl.Layout.Column = 1;

h.dd_res_phase = uidropdown(gl, 'Items', {'-'}, 'Enable', 'off');
h.dd_res_phase.Layout.Row = 4; h.dd_res_phase.Layout.Column = 2;

lbl = uilabel(gl, 'Text', 'Iter:', 'HorizontalAlignment', 'right');
h.lbl_iter = lbl;
lbl.Layout.Row = 4; lbl.Layout.Column = 3;

h.sef_res_iter = uieditfield(gl, 'numeric', 'Value', 0, 'Enable', 'off');
h.sef_res_iter.Layout.Row = 4; h.sef_res_iter.Layout.Column = 4;

h.btn_export = uibutton(gl, 'Text', '途中解を出力', 'Enable', 'off');
h.btn_export.Layout.Row = 5;
h.btn_export.Layout.Column = 2;

% Plot Button
h.btn_plot = uibutton(gl, 'Text', 'Plot History', 'Enable', 'off');
h.btn_plot.Layout.Row = 5; h.btn_plot.Layout.Column = [3 4];

return
end
