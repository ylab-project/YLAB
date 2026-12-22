function tf = is_better_lsr_point(fval, maxvio, fval0, maxvio0)
%is_better_lsr_point - 評価した候補が現在の最良解より良いか判定する
%
%   tf = is_better_lsr_point(fval, maxvio, fval0, maxvio0) は、
%   両方が許容解なら目的関数値、最大違反量の順に比べ、どちらかが
%   許容解でなければ最大違反量、目的関数値の順に比べる。小さい方を
%   良いとし、どちらも等しければ偽を返す。
%
%   入力引数:
%     fval, maxvio   - 候補の目的関数値と最大違反量
%     fval0, maxvio0 - 現在の最良解の目的関数値と最大違反量
%
%   出力引数:
%     tf - 候補の方が良い場合に真

if maxvio <= PRM.TOL_MAX_VIOLATION && maxvio0 <= PRM.TOL_MAX_VIOLATION
  tf = fval < fval0 || (fval == fval0 && maxvio < maxvio0);
else
  % 片方だけが許容解の場合も、最大違反量の小さい方が優先される。
  tf = maxvio < maxvio0 || (maxvio == maxvio0 && fval < fval0);
end

return
end
