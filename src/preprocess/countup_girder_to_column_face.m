function [idmec1, idmec2] = countup_girder_to_column_face(com)
%countup_girder_to_column_face - 梁端に接続する柱の部材番号を求める
%
%   [idmec1, idmec2] = countup_girder_to_column_face(com) は、
%   梁端の節点に接続する柱を下層から順に並べる。断面符号が同じでも
%   配置ごとに回転角が異なるため、柱の部材番号で参照する。
%
%   入力引数:
%     com - 柱・梁の端節点を持つ共通データ
%
%   出力引数:
%     idmec1 - 梁の左端に接続する柱の部材番号 [nmeg×ncol]
%     idmec2 - 梁の右端に接続する柱の部材番号 [nmeg×ncol]
%       柱頭が梁端にある下層の柱、柱脚が梁端にある上層の柱の順に並べ、
%       柱のない欄は0とする。

mc = com.member.column;
mg = com.member.girder;
% 同一化した節点には上下それぞれ複数の柱が接続する。
idmec1 = [countup_column_at_node(mc.idnode2, mg.idnode1) ...
  countup_column_at_node(mc.idnode1, mg.idnode1)];
idmec2 = [countup_column_at_node(mc.idnode2, mg.idnode2) ...
  countup_column_at_node(mc.idnode1, mg.idnode2)];

return
end
