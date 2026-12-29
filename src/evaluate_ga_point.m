function point = evaluate_ga_point(secdim, com, options)
%evaluate_ga_point - 選定した断面と製品行でGAの採用候補を再評価する
%
%   point = evaluate_ga_point(secdim, com, options) は、選んだ断面から
%   設計変数を求め直す。比較できない候補は空の構造体とする。
%
%   入力引数:
%     secdim - 製品行を含む選定断面 [nsec×7]
%     com - 架構と断面の共通データ
%     options - 解析条件と制約の許容差
%
%   出力引数:
%     point - 設計変数、評価断面、目的関数値と最大違反量

point = struct([]);
xvar = write_back_xvar(secdim, com, options);
if any(~isfinite(xvar))
  return
end
fval = objective_lsr(secdim, com.secmgr, com.steel_cost, com.section);
if ~isfinite(fval)
  return
end
com = update_frame_data(secdim, com, options);
cvec = analysis_constraint(xvar, secdim, com, options);
cvec(cvec <= options.tau) = 0;
maxvio = max([0; cvec(:)], [], 'includenan');
if isfinite(maxvio)
  point = struct('xvar', xvar, 'secdim', secdim, 'fval', fval, ...
    'maxvio', maxvio);
end

return
end
