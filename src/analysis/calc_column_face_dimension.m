function [face_x, face_y] = calc_column_face_dimension(secdim, stype, ...
  face, cbsDf)
%calc_column_face_dimension - 梁端から控除する柱面の寸法を求める
%
%   [face_x, face_y] = calc_column_face_dimension(secdim, stype, face,
%     cbsDf) は、select_column_face で選んだ梁端の柱について、自重と
%   積算で控除する回転前のX・Y方向の柱面寸法を返す。RC柱は荷重剛性用の
%   寸法、S柱に接続するRC梁端は柱脚断面の基礎柱の幅とする。柱を
%   選ばない梁端は0とする。
%
%   入力引数:
%     secdim - 断面寸法 [nsec×ncol] (mm)
%     stype  - 断面タイプ [nsec×1]
%     face   - select_column_face の結果を持つ構造体
%              （.idsec_face, .idseccb_face, .is_foundation [nmeg×2]）
%     cbsDf  - 柱脚断面の基礎柱の幅 [ncb×1] (mm)
%
%   出力引数:
%     face_x - 回転前のX方向の柱面寸法 [nmeg×2] (mm)
%     face_y - 回転前のY方向の柱面寸法 [nmeg×2] (mm)

Dc = [0 0; calc_column_outer_size(secdim, stype, 3)];
face_x = reshape(Dc(face.idsec_face + 1, 1), size(face.idsec_face));
face_y = reshape(Dc(face.idsec_face + 1, 2), size(face.idsec_face));
Df = [0; cbsDf(:)];
Df_face = reshape(Df(face.idseccb_face + 1), size(face.idseccb_face));
face_x(face.is_foundation) = Df_face(face.is_foundation);
face_y(face.is_foundation) = Df_face(face.is_foundation);

return
end
