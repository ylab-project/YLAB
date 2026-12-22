function ksmat = regularize_inactive_dofs(ksmat, k_tol, fvec, f_abs, ...
  idf2node, loadcase_names, node)
%regularize_inactive_dofs - 無荷重の孤立自由度に対角剛性を設定する
%
%   ksmat = regularize_inactive_dofs(ksmat, k_tol, fvec, f_abs, ...
%     idf2node, loadcase_names, node) は、支点剛性を反映した後に
%   未使用の番号を含む全自由度を調べる。剛性がなく荷重が残る
%   自由度は拘束せず、荷重ケースと作用する外力を報告する。
%
%   入力引数:
%     ksmat - 解く直前の帯行列 [ndf×nbw]
%     k_tol - 各対角項の丸め誤差の許容値 [ndf×1]
%     fvec - 同時に解く外力 [ndf×nlc]
%     f_abs - 相殺前の外力各項の絶対値和 [ndf×nlc]
%     idf2node - 自由度に対応する節点番号と成分 [ndf×2]
%     loadcase_names - 荷重ケース名
%     node - 層名と通り名を含む節点情報
%
%   出力引数:
%     ksmat - 数値上の拘束を加えた帯行列 [ndf×nbw]

idf = find(abs(ksmat(:,1)) <= k_tol);
if isempty(idf)
  return
end

% 一括解析では、どれか1ケースでも荷重が残れば固定できない。
[i, ilc] = find(abs(fvec(idf,:)) > PRM.TOL_DOF_ROUNDOFF*f_abs(idf,:), 1);
if ~isempty(i)
  j = idf(i);
  in = idf2node(j,1);
  if in == 0
    position = '未使用番号';
    value = sprintf('%g', fvec(j,ilc));
  else
    names = {'PX','PY','PZ','MX','MY','MZ'};
    units = {'N','N','N','N.mm','N.mm','N.mm'};
    k = idf2node(j,2);
    position = sprintf('節点番号%d %s/%s/%s %s', in, node.zname{in}, ...
      node.xname{in}, node.yname{in}, names{k});
    value = sprintf('%g %s', fvec(j,ilc), units{k});
  end
  throw_err('Analysis', 'InactiveDofLoaded', j, position, ...
    char(loadcase_names(ilc)), value);
end
ksmat(idf,1) = PRM.STIFF_DOF_REGULARIZATION;

return
end
