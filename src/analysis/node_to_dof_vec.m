function [fvec, f_abs] = node_to_dof_vec(f_raw, node, story, ndf, ...
  apply_eccentric, f_raw_abs)
%node_to_dof_vec - 節点荷重を自由度番号ごとに合算する
%
%   [fvec, f_abs] = node_to_dof_vec(f_raw, node, story, ndf, ...
%     apply_eccentric, f_raw_abs) は、剛床の偏心を考慮して外力を
%   集め、同じ自由度に加わる各項の絶対値も別に合算する。
%
%   入力引数:
%     f_raw - 節点荷重 [nnode×6×nlc]（PX、PY、PZ、MX、MY、MZ）
%             力はN、モーメントはN.mm
%     node - 自由度番号dof、重心からの距離xrとyr (mm)、層番号idstory
%     story - 各層の剛床仮定isrigid
%     ndf - 自由度数
%     apply_eccentric - 偏心を考慮する場合はtrue
%     f_raw_abs - 節点ごとの各項の絶対値和 [nnode×6×nlc]
%
%   出力引数:
%     fvec - 自由度別の外力 [ndf×nlc]
%     f_abs - 集約前の各項の絶対値和 [ndf×nlc]

nnode = size(f_raw, 1);
nlc = size(f_raw, 3);
idn2df = node.dof;
xr = node.xr;
yr = node.yr;
idstory = node.idstory;
isrigid = story.isrigid;

fvec = zeros(ndf, nlc);
for ilc = 1:nlc
  for in = 1:nnode
    idof = idn2df(in, :);
    f_in = reshape(f_raw(in, :, ilc), 6, 1);
    fvec(idof, ilc) = fvec(idof, ilc) + f_in;
    if ~apply_eccentric
      continue
    end
    is_ = idstory(in);
    if is_ > 0 && isrigid(is_)
      Mz_add = f_in(1)*(-yr(in)) + f_in(2)*xr(in);
      fvec(idof(6), ilc) = fvec(idof(6), ilc) + Mz_add;
    end
  end
end

% 符号付きの外力は上記の加算順を保ち、絶対値和は一括集計する。
if apply_eccentric
  ids = find(idstory > 0);
  ids = ids(isrigid(idstory(ids)));
  f_raw_abs(ids,6,:) = f_raw_abs(ids,6,:) ...
    + abs(yr(ids)).*f_raw_abs(ids,1,:) + abs(xr(ids)).*f_raw_abs(ids,2,:);
end
S = sparse(idn2df(:), (1:6*nnode)', 1, ndf, 6*nnode);
f_abs = S * reshape(f_raw_abs, [], nlc);

return
end
