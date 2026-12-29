function ga_history = read_ga_history(m)
%read_ga_history - GA履歴を読み、試行の記録を現行形式にそろえる
%
%   ga_history = read_ga_history(m) は、旧形式を全候補による1フェーズの
%   探索に直し、終了処理による評価と世代上限での停止理由を補正する。
%   元のファイルには書き込まない。
%
%   入力引数:
%     m - 履歴ファイルに対応するmatfileオブジェクト
%
%   出力引数:
%     ga_history - GA履歴の構造体。利用できる試行がなければ空。trialsは
%                  {フェーズ, 試行}、stvalsはフェーズ別の候補列

ga_history = m.ga_history;
if ~isfield(ga_history, 'format') || ~ismember(ga_history.format, ...
    {'GA-1', 'GA-2', 'GA-3'}) || ~isfield(ga_history, 'trials') ...
    || isempty(ga_history.trials)
  ga_history = [];
  return
end
if strcmp(ga_history.format, 'GA-3')
  if ~isfield(ga_history, 'phase') || isempty(ga_history.phase)
    ga_history = [];
    return
  end
  if ~isfield(ga_history, 'stvals')
    % 当初のGA-3は、同じフェーズの候補列を試行ごとに保存していた。
    [np, nt] = size(ga_history.trials);
    ga_history.stvals = cell(1, np);
    for p = 1:np
      for k = 1:nt
        t = ga_history.trials{p, k};
        if ~isempty(t)
          ga_history.stvals{p} = t.stvals;
          ga_history.trials{p, k} = rmfield(t, 'stvals');
        end
      end
    end
  end
  return
end
if ~all(isfield(ga_history, {'xvar0', 'stvals'}))
  ga_history = [];
  return
end
% 旧形式は試行ごとに全候補で1回だけ探索し、初期値と候補列は共通。
ga_history.phase = 999;
ga_history.stvals = {ga_history.stvals};
for k = 1:numel(ga_history.trials)
  ga_history.trials{k}.xvar0 = ga_history.xvar0;
end
if strcmp(ga_history.format, 'GA-2')
  return
end
for k = 1:numel(ga_history.trials)
  t = ga_history.trials{k};
  t.part = [];
  t.generation_funccount = t.funccount;
  % 旧形式では終了処理で最終候補をもう一度評価していた。
  if ~isempty(t.exitflag) && size(t.calls, 1) >= 2 ...
      && isequal(t.calls(end-1:end,1), {'objective';'constraint'}) ...
      && isequal(t.calls{end-1, 2}, t.intx, t.calls{end, 2})
    t.calls(end-1:end, :) = [];
    t.generation_funccount = t.funccount - 1;
  end
  % 旧形式では照合後の時間判定で世代上限の停止理由が失われた。
  if isequal(t.exitflag, -5) && t.generation == ...
      t.initial.generation + t.initial.maxiter
    t.exitflag = 0;
    t.message = '世代上限に到達しました。';
  end
  ga_history.trials{k} = t;
end
ga_history.format = 'GA-2';

return
end
