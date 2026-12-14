function iwfs = get_stiffening_iwfs(girder, ids)
%get_stiffening_iwfs - 横補剛の検定結果を表示するH形鋼梁の連番を返す
%
%   iwfs = get_stiffening_iwfs(girder, ids) は、分割前の梁ごとに、
%   左右いずれかの端が検定対象となる最初の梁を選び、H形鋼梁の連番に
%   変換する。
%
%   入力引数:
%     girder - 両端の検定対象とH形鋼梁の連番を持つ梁の部材情報
%     ids    - 名目梁を構成する梁の番号（左端から順）
%
%   出力引数:
%     iwfs - 横補剛の検定結果を参照するH形鋼梁の連番（対象がなければ空）

% 左端がピンの分割梁では、右端を持つ梁の結果を使う。
i = find(any(girder.slr_is_target(ids, :), 2), 1);
iwfs = girder.idmewfs(ids(i));

return
end
