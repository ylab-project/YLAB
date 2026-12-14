function outer_size = calc_column_outer_size(secdim, stype, rc_size_column)
%calc_column_outer_size - 柱のX・Y方向の外形寸法を取得
%
%   outer_size = calc_column_outer_size(secdim, stype, rc_size_column)
%   は、断面寸法と断面タイプから、フェイス位置・剛域・柱面控除に使う
%   柱の回転前のX方向・Y方向の外形寸法を返す。X方向強軸のH形鋼柱と
%   断面性能で指定した柱はせいをX方向、幅をY方向、Y方向強軸のH形鋼柱は
%   その逆、角形鋼管・円形鋼管はD×Dとする。RC柱は用途で読む列が
%   異なる（フェイス位置・剛域・座屈長の柱面控除は第1・2列の断面寸法、
%   自重・積算用の柱面控除は第3・4列の荷重剛性用寸法）ため、指定された
%   列をX方向、次の列をY方向の寸法とする。
%   柱の回転は呼び出し元が柱ごとに与える。
%   全断面を渡す場合、呼び出し元は柱の断面番号で結果を参照する。
%
%   入力引数:
%     secdim         - 断面寸法配列 [n×ncol]
%     stype          - 断面タイプ [n×1]
%     rc_size_column - RC柱のX方向寸法として読むsecdimの列番号 (scalar)
%
%   出力引数:
%     outer_size - 外形寸法 [n×2]（列1: X方向、列2: Y方向）

stype = stype(:);
outer_size = zeros(numel(stype), 2);

is_h = stype == PRM.CWFS;
outer_size(is_h, :) = secdim(is_h, [1 2]);
% 断面性能で指定した柱は、回転前のせいと幅をH形鋼柱と同じ順に読む。
is_direct = stype == PRM.SECPROP_DIRECT;
outer_size(is_direct, :) = secdim(is_direct, [1 2]);
is_i = stype == PRM.CWFSI;
outer_size(is_i, :) = secdim(is_i, [2 1]);
is_tube = stype == PRM.HSS | stype == PRM.HSR;
outer_size(is_tube, :) = secdim(is_tube, [1 1]);
is_rc = stype == PRM.RCRS;
outer_size(is_rc, :) = secdim(is_rc, rc_size_column + [0 1]);

return
end
