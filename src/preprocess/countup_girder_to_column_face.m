function [idmec1, idmec2] = countup_girder_to_column_face(com)
%countup_girder_to_column_face - 梁端に接続する柱の部材番号を求める
%
%   [idmec1, idmec2] = countup_girder_to_column_face(com) は、
%   梁端の節点に接続する柱を下層から順に並べる。断面符号が同じでも
%   配置ごとに回転角が異なるため、柱の部材番号で参照する。
%
%   入力引数:
%     com - 柱・梁の端節点と部材数を持つ共通データ
%
%   出力引数:
%     idmec1 - 梁の左端に接続する柱の部材番号 [nmeg×接続数]
%     idmec2 - 梁の右端に接続する柱の部材番号 [nmeg×接続数]
%       両端共通で最低2列を確保し、柱のない欄は0とする。

mc = com.member.column;
mg = com.member.girder;
% 同一化した節点には上下それぞれ複数の柱が接続する。
% 下層柱の柱頭を上層柱の柱脚より先に登録する。
idnode = [mc.idnode2; mc.idnode1];
idmec = repmat((1:com.nmec)', 2, 1);
ncol = max([2; accumarray(idnode, 1)]);
ids = zeros(com.nnode, ncol);
for i = 1:numel(idnode)
  in = idnode(i);
  j = find(ids(in, :) == 0, 1);
  ids(in, j) = idmec(i);
end
idmec1 = ids(mg.idnode1, :);
idmec2 = ids(mg.idnode2, :);

return
end
