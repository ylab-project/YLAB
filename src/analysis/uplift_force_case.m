function f = uplift_force_case(idn2df, idsup2n, isfixedsup, rvec, ...
  isuplifted_ilc, ndf)
%uplift_force_case - 浮き上がった支点の長期反力を打ち消す力（単一ケース）
%
%   f = uplift_force_case(idn2df, idsup2n, isfixedsup, rvec, ...
%     isuplifted_ilc, ndf) は、鉛直ばねを解除した支点に加える、
%   長期反力と逆向きの節点力を返す。
%
%   入力引数:
%     idn2df - 節点→自由度変換 [nnode×6]
%     idsup2n - 支点→節点変換 [nsup×1]
%     isfixedsup - 支点拘束 [nsup×6]
%     rvec - 反力ベクトル [ns6×nlc]
%     isuplifted_ilc - 浮き上がり [nsup×1]
%     ndf - 自由度数
%
%   出力引数:
%     f - 浮き上がりの補正力 [ndf×1]

f = zeros(ndf, 1);
for isj = 1:length(idsup2n)
  if isfixedsup(isj, 3) && isuplifted_ilc(isj)
    ijf = idn2df(idsup2n(isj), 3);
    ir = (isj - 1) * 6 + 3;
    f(ijf) = -rvec(ir, 1);
  end
end

return
end
