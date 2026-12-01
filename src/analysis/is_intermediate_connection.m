function is_intermediate = is_intermediate_connection(idnode, idg, girder)
%is_intermediate_connection - 柱の接続点が通し梁の中間端かを判定する
%
%   is_intermediate = is_intermediate_connection(idnode, idg, girder)
%   は、梁始端との一致を優先し、該当する端の通し指定を返す。
%
%   入力引数:
%     idnode - 柱端の節点番号 [nmec×1]
%     idg - 柱面の梁番号 [nmec×4]（0は梁なし）
%     girder - 梁部材の節点番号idnode1/2と通し指定isthrough
%
%   出力引数:
%     is_intermediate - 通し梁の中間端への接続 [nmec×4]

idnode1 = [0; girder.idnode1];
idnode2 = [0; girder.idnode2];
isthrough1 = [false; girder.isthrough(:, 1)];
isthrough2 = [false; girder.isthrough(:, 2)];
is_start = reshape(idnode1(idg + 1), size(idg)) == idnode;
is_intermediate = (is_start & reshape(isthrough1(idg + 1), ...
  size(idg))) | (~is_start & reshape(idnode2(idg + 1), ...
  size(idg)) == idnode & reshape(isthrough2(idg + 1), size(idg)));

return
end
