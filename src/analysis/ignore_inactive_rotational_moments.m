function [fvec, f_abs, ignored_node] = ...
  ignore_inactive_rotational_moments(ksmat, k_tol, fvec, f_abs, ...
  idf2node, nnode)
%ignore_inactive_rotational_moments - 回転剛性のない節点の外力を調整
%
%   [fvec, f_abs, ignored_node] = ignore_inactive_rotational_moments( ...
%     ksmat, k_tol, fvec, f_abs, idf2node, nnode) は、反復前から
%   支点を含めて回転剛性がないX・Y軸回りのモーメントを記録する。
%
%   入力引数:
%     ksmat      - 支点剛性を加えた初期の帯行列 [ndf×nbw]
%     k_tol      - 自由度別の剛性判定の許容値 [ndf×1]
%     fvec       - 外力 [ndf×nlc]
%     f_abs      - 外力各項の絶対値和 [ndf×nlc]
%     idf2node   - 自由度から節点・成分への変換 [ndf×2]
%     nnode      - 同一化の移動元を含む節点数
%
%   出力引数:
%     fvec         - モーメントを除いた外力
%     f_abs        - 対応する寄与を除いた絶対値和
%     ignored_node - 無視した節点モーメント [nnode×6×nlc] (N.mm)

is_inactive = ismember(idf2node(:,2), [4 5]) & abs(ksmat(:,1)) <= k_tol;

nlc = size(fvec,2);
ignored_node = zeros(nnode,6,nlc);
inactive_dofs = find(is_inactive);
for idf = reshape(inactive_dofs,1,[])
  idnode = idf2node(idf,1);
  comp = idf2node(idf,2);
  ignored_node(idnode,comp,:) = reshape(fvec(idf,:),1,1,nlc);
end

fvec(is_inactive,:) = 0;
f_abs(is_inactive,:) = 0;

return
end
