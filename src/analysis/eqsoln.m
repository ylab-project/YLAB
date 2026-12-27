function [d, recovery] = eqsoln(s, f, loadcase_names, iter)
%eqsoln - 対称帯行列の連立方程式を解く
%
%   [d, recovery] = eqsoln(s, f, loadcase_names, iter) は、
%   疎行列のコレスキー分解を試み、分解失敗時と対角項の精度が
%   失われた場合はMINRESで解く。復旧したケースだけを記録する。
%
%   入力引数:
%     s - 上三角の帯行列 [ndf×nbw]。第1列は対角項で、余白は0
%     f - 荷重ケース別の外力 [ndf×nlc]
%     loadcase_names - 荷重ケース名
%     iter - 架構解析の反復回（一括解析は0）
%
%   出力引数:
%     d - 変位と回転角 [ndf×nlc]
%     recovery - 復旧した荷重ケース名、反復回、相対残差、切替理由

ndf = size(s, 1);
recovery = struct('name', {}, 'iter', {}, 'relres', {}, 'reason', {});

% 帯行列の第k列には列番号と行番号の差がk-1の項が入る。
% 非ゼロ項を元の自由度番号に対応させ、上三角だけを格納する。
[row, col, val] = find(s);
ss = sparse(row, row + col - 1, val, ndf, ndf);
[R, flag, p] = chol(ss, 'vector');
d = zeros(size(f));
% 丸め誤差で分解が成功する場合に備え、消去後の対角項を
% 並べ替えに対応する元の対角項と比較する。
v = s(:,1);
if flag == 0 && all(diag(R).^2 > PRM.TOL_DOF_ROUNDOFF*v(p))
  % 分解時の並べ替えをすべての右辺に適用し、元の番号で返す。
  d(p,:) = R \ (R' \ f(p,:));
  return
end

if flag == 0
  reason = '分解後の対角項が微小';
else
  reason = 'コレスキー分解失敗';
end

% MINRESの行列積と残差の検算には上下両側の係数が必要となる。
K = ss + triu(ss,1)';
% 非正の対角項では尺度を変えず、剛性そのものは変更しない。
v(v <= 0) = 1;
D = spdiags(1 ./ sqrt(v), 0, ndf, ndf);
A = D*K*D;
% 外力がゼロのケースは初期値が解なので反復も復旧通知も不要。
ilcset = find(any(f,1));
recovery = repmat(struct('name', '', 'iter', iter, 'relres', 0, ...
  'reason', reason), 1, numel(ilcset));
for i = 1:numel(ilcset)
  ilc = ilcset(i);
  recovery(i).name = char(loadcase_names(ilc));
  [d(:,ilc), recovery(i).relres] = eqsoln_fallback_local(K, D, A, ...
    f(:,ilc), recovery(i).name, iter, reason);
end

return
end

function [u, relres] = eqsoln_fallback_local(K, D, A, f, name, ...
  iter, reason)
%eqsoln_fallback_local - 尺度調整後の反復解を元の式で検算する
%
%   [u, relres] = eqsoln_fallback_local(K, D, A, f, name, ...
%     iter, reason) は、
%   ゼロを初期値として解を求め、必要なときだけ残差を1回補正する。
%
%   入力引数:
%     K - 元の剛性行列
%     D - 尺度調整用の対角行列
%     A - 尺度調整後の行列 D*K*D
%     f - 1ケースの外力
%     name - 荷重ケース名
%     iter - 架構解析の反復回
%     reason - MINRESへの切替理由
%
%   出力引数:
%     u - 元の尺度に戻した変位と回転角
%     relres - 元の式で求めた相対残差

u = zeros(size(f));
fnorm = norm(f);

% 初回は外力、補正時は元の式で釣り合っていない力を右辺にする。
r = f;
for step = 1:2
  [y, flag] = minres(A, D*r, PRM.TOL_MINRES, PRM.MAX_ITER_MINRES);
  if flag ~= 0 || ~all(isfinite(y))
    throw_err('Analysis', 'MinresFailed', reason, name, iter, ...
      sprintf('求解%d回目、終了フラグ%d', step, flag));
  end
  u = u + D*y;
  r = f - K*u;
  relres = norm(r) / fnorm;
  if ~all(isfinite(u)) || ~isfinite(relres)
    throw_err('Analysis', 'MinresFailed', reason, name, iter, ...
      '変位または残差が有限値ではありません');
  end
  if relres <= PRM.TOL_MINRES
    return
  end
end
throw_err('Analysis', 'MinresFailed', reason, name, iter, ...
  sprintf('補正後の相対残差 %g', relres));

return
end
