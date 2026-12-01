function idsec = select_column_face(idsec_face, is_steel_g, is_steel_sec)
%select_column_face - 梁端で控除する柱の断面番号を選ぶ
%
%   idsec = select_column_face(idsec_face, is_steel_g, is_steel_sec)
%   は、S梁では最初のS柱、RC梁では最初の対面柱の断面番号を返す。
%   対面柱の並び順を保ち、下層柱を優先する。
%
%   入力引数:
%     idsec_face - 梁端の対面柱断面番号 [nmeg×ncol]（0は柱なし）
%     is_steel_g - 梁がS造か [nmeg×1]
%     is_steel_sec - 各断面がS造か [nsec×1]
%
%   出力引数:
%     idsec - 選択した柱の統一断面番号 [nmeg×1]（0は対象なし）

steel = [false; is_steel_sec];
ids = idsec_face > 0 & (~is_steel_g | reshape(steel(idsec_face + 1), ...
  size(idsec_face)));
[found, column] = max(ids, [], 2);
idsec = idsec_face(sub2ind(size(idsec_face), (1:size(idsec_face, 1))', ...
  column));
idsec(~found) = 0;

return
end
