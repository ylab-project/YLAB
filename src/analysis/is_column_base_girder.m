function ids = is_column_base_girder(idnode1, idnode2, is_steel_c, ...
  idg, is_steel_g, girder)
%is_column_base_girder - 柱脚で部材長に梁せいを加える梁を判定する
%
%   ids = is_column_base_girder(idnode1, idnode2, is_steel_c, idg,
%     is_steel_g, girder) は、下階に同じ構造種別の柱がない柱脚で
%   柱と同じ構造種別の梁を選ぶ。一本部材の中間では他方向の梁も
%   除く。S柱にRC梁が取り付く場合はS梁も除く。
%
%   入力引数:
%     idnode1 - 分割前の柱脚の節点番号 [nc×1]
%     idnode2 - 柱頭の節点番号 [nc×1]
%     is_steel_c - S柱の判定 [nc×1]
%     idg - 柱脚に取り付く梁の番号 [nc×n]（0は梁なし）
%     is_steel_g - 先頭に梁なしのfalseを置いたS梁の判定 [ng+1×1]
%     girder - 梁端の節点番号と一本部材の指定
%
%   出力引数:
%     ids - 柱脚で梁せいを加える対象 [nc×n]

% 同一化した節点では、どの下階柱と構造種別が一致しても連続する。
is_lower_column_missing = ~ismember([idnode1 is_steel_c], ...
  [idnode2 is_steel_c], 'rows');
% 一本部材の中間では直交方向の梁も柱脚の加算に使わない。
is_intermediate = is_intermediate_connection(idnode1, idg, girder);
steel = reshape(is_steel_g(idg + 1), size(idg));
ids = idg > 0 & steel == is_steel_c & is_lower_column_missing & ...
  ~any(is_intermediate, 2);
ids(is_steel_c & any(idg > 0 & ~steel, 2), :) = false;

return
end
