function exitflag = get_ga_exitflag(flag, maxvio)
%get_ga_exitflag - 再評価した許容判定とGAの停止理由を照合する
%
%   exitflag = get_ga_exitflag(flag, maxvio) は、違反解を採用した
%   場合に制約違反を優先し、許容解には停止理由を反映する。
%
%   入力引数:
%     flag - gaの終了値
%     maxvio - 評価できた候補の最大違反量
%
%   出力引数:
%     exitflag - YLABの終了値

switch flag
  case {1, 4}
    exitflag = PRM.EXITFLAG_CONVERGED;
  case 3
    exitflag = PRM.EXITFLAG_NO_IMPROVEMENT;
  case {0, -2}
    exitflag = PRM.EXITFLAG_MAXITER;
  case -5
    exitflag = PRM.EXITFLAG_TIMEOUT;
  otherwise
    throw_err('Internal', 'UnexpectedExitflag', flag);
end
if maxvio > PRM.TOL_MAX_VIOLATION
  exitflag = PRM.EXITFLAG_NO_FEASIBLE;
end

return
end
