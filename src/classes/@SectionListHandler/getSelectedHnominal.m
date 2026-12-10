function H = getSelectedHnominal(obj, secdim)
%getSelectedHnominal - 選定したH形鋼の製品行から公称せいを読む
%
%   H = getSelectedHnominal(obj, secdim) は、選定時のリスト番号と
%   製品行番号を使い、入力した断面と同じ順に公称せいを返す。
%
%   入力引数:
%     obj    - 製品表と断面寸法を保持する断面リスト
%     secdim - 選定済みのH形鋼の断面寸法と製品行 [n×7]
%
%   出力引数:
%     H - 選定製品の公称せい [n×1] (mm)

H = zeros(size(secdim, 1), 1);
lists = secdim(:, PRM.MAPPED_SECDIM_SLIST);
for il = reshape(unique(lists), 1, [])
  is_list = lists == il;
  rows = secdim(is_list, PRM.MAPPED_SECDIM_SECTION);
  H(is_list) = obj.dimension_array{il}(rows, PRM.SECDIM_WFS_H_NOM);
end

return
end
