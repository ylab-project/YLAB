function idsec = getSectionsWithSameRepresentative(obj, isec)
%getSectionsWithSameRepresentative - 同じ代表断面に属する断面番号を返す
%
%   idsec = getSectionsWithSameRepresentative(obj, isec) は、指定断面と
%   同じ代表断面に属するすべての断面番号を断面番号順に返す。
%
%   入力引数:
%     obj  - 固定した断面対応の管理オブジェクト
%     isec - 所属断面のいずれかの断面番号（スカラー）
%
%   出力引数:
%     idsec - 所属断面の番号 [n×1]

idsec = find(obj.idsec2srep_ == obj.idsec2srep_(isec));

return
end
