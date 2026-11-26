function sigu = calc_F2sigu(F)
%calc_F2sigu - 基準強度から引張強さを求める
%
%   sigu = calc_F2sigu(F) は、鋼材の基準強度に対応する引張強さを返す。
%   基準強度235・295（BCR295を含む）は400、325は490とする。
%   対応しない基準強度は0とする。
%
%   入力引数:
%     F - 基準強度（任意の形の配列） (N/mm^2)
%
%   出力引数:
%     sigu - 引張強さ（Fと同じ形） (N/mm^2)

sigu = zeros(size(F));
sigu(F == 235 | F == 295) = 400;
sigu(F == 325) = 490;

return
end
