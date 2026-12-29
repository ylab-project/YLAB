function tf = is_ga_trial_pending(t)
%is_ga_trial_pending - 保存した試行に続きの探索が必要か判定する
%
%   tf = is_ga_trial_pending(t) は、未完了の試行と世代上限より
%   前に時間切れで止まった試行を再開対象とする。
%
%   入力引数:
%     t - GAの試行記録
%
%   出力引数:
%     tf - 再開する試行ならtrue

tf = isempty(t.exitflag) || (t.exitflag == -5 && ...
  t.generation < t.initial.generation + t.initial.maxiter);

return
end
