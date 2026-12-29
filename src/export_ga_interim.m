function export_ga_interim(ga_history, com, options)
%export_ga_interim - GAを進めずに保存候補を別CSVへ出力する
%
%   export_ga_interim(ga_history, com, options) は、各試行で
%   最後に評価したフェーズの最終候補と集団を再評価し、
%   重複を除いた上位の候補を試行ごとに出力する。
%
%   入力引数:
%     ga_history - 照合したGAの履歴
%     com, options - 架構と出力条件
%
%   出力引数:
%     なし（指定した新規CSVへ出力）

file = options.outputfile;
if isfile(file) || isfolder(file) || ~endsWith(file, '.csv', ...
    'IgnoreCase', true)
  throw_err('Input', 'InvalidOptions', ...
    '新しい途中解CSV名を指定してください。');
end
trials = ga_history.trials;
rows = cell(1, size(trials, 2));
% フェーズ開始直後の中断では、直前の評価済み集団を出力する。
evaluated = cellfun(@(t) ~isempty(t) && t.generation >= 0, trials);
for k = 1:numel(rows)
  p = find(evaluated(:, k), 1, 'last');
  if isempty(p)
    continue
  end
  trial = trials{p, k};
  options = set_optimization_phase(com, options, ga_history.phase(p));
  intx = [trial.intx; trial.population];
  points = evaluate_ga_candidates(intx, com, options, ...
    trial.xvar0, ga_history.stvals{p});
  if isempty(points)
    continue
  end
  n = min(PRM.MAX_NUM_GA_INTERIM_CANDIDATE, numel(points));
  points = points(1:n);
  rank = (1:n)';
  v = [points.maxvio]';
  x = reshape([points.xvar], [], n)';
  secdim = points(1).secdim;
  dims = reshape([points.secdim], [], n)';
  % フェーズは探索順で示す。旧形式の全候補による探索も第1とする。
  rows{k} = [repmat([trial.idtrial, p, trial.generation], n, 1), ...
    rank, [points.fval]', v, v <= PRM.TOL_MAX_VIOLATION, x, dims];
end
if all(cellfun(@isempty, rows))
  throw_err('Input', 'InvalidOptions', ...
    '再評価できる保存候補がありません。');
end

[fid, message] = fopen(file, 'w', 'n', 'Shift_JIS');
if fid < 0
  throw_err('IO', 'FileNotWritable', '途中解CSV', sprintf('%s: %s', ...
    file, message));
end
cleanup = onCleanup(@() fclose(fid));
fprintf(fid, '試行,フェーズ,世代,順位,目的関数値,最大違反量,探索時許容');
fprintf(fid, ',設計変数%d', 1:com.nvar);
for j = 1:size(secdim, 2)
  switch j
    case PRM.MAPPED_SECDIM_SLIST
      label = '断面リスト番号';
    case PRM.MAPPED_SECDIM_SECTION
      label = '製品行';
    otherwise
      label = sprintf('寸法%d', j);
  end
  fprintf(fid, [',断面%d_' label], 1:size(secdim, 1));
end
fprintf(fid, '\r\n');
for k = 1:numel(rows)
  for i = 1:size(rows{k}, 1)
    fprintf(fid, '%d', rows{k}(i, 1));
    fprintf(fid, ',%.17g', rows{k}(i, 2:end));
    fprintf(fid, '\r\n');
  end
end
fprintf('GA 途中解を出力しました（%s）。\n', file);

return
end
