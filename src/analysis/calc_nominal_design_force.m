function dfn0 = calc_nominal_design_force(df0, nominal_property, ...
  member, lf, lcdir)
%calc_nominal_design_force - 名目部材の端部設計応力を集約する
%
%   dfn0 = calc_nominal_design_force(df0, nominal_property, member,
%     lf, lcdir) は、構成要素の両端から名目部材の設計応力を取得する。
%   全名目部材でi端は先頭要素、j端は末尾要素から採る。ブレース分割柱の
%   柱脚軸力・せん断力は、ブレースの取り付き位置の上側から採る。
%   曲げは端部応力採用位置のオプションに従って補正した値を使い、
%   ブレース分割柱の地震時は、フェイス位置のある側の区間から採る。
%
%   入力引数:
%     df0              - 位置補正済みの設計応力 [nme×12×nlc]
%                        各端はN・Qの3成分、Mの3成分の順
%     nominal_property - 名目部材と構成要素の対応
%     member           - 柱種別、分割相手と部材・名目部材の対応
%     lf               - フェイス長の構造体 (mm)
%                        （.columnx, .columny [nmec×2]）
%                        分割した柱では、両区間へ配分した値
%     lcdir            - 荷重ケース方向 [nlc×1]
%
%   出力引数:
%     dfn0 - 名目部材の設計応力 [nnm×12×nlc]（df0と同じ符号・単位）

% 名目部材の構成要素、柱から部材への対応、柱種別を取り出す
nnm = size(nominal_property.idme,1);
idnm2m = nominal_property.idme;
idmc2m = member.column.idme;
ctype = member.column.type;

% 名目部材ごとに、先頭の要素からi端(成分1-6)、
% 末尾の要素からj端(成分7-12)の設計応力を取得する。
% 単一要素の部材では先頭と末尾が同じ要素になる。
% nsubは構成要素数、imtは末尾要素の部材番号
nsub = sum(idnm2m > 0, 2);
imt = idnm2m(sub2ind(size(idnm2m), (1:nnm).', nsub));
dfn0 = df0(idnm2m(:,1),:,:);
dfn0(:,7:12,:) = df0(imt,7:12,:);

% ブレース分割柱の柱脚N・Q(成分1-3)を上側区間の値に置き換える。
% ic_base・ic_topは下側区間・上側区間の柱番号、im_base・im_topは
% その部材番号とする。
ic_top = find(ctype == PRM.COLUMN_FOR_BRACE_BODY);
ic_base = member.column.idsplit(ic_top);
im_top = idmc2m(ic_top);
im_base = idmc2m(ic_base);
inm = member.property.idnominal(im_top);
dfn0(inm,1:3,:) = df0(im_top,1:3,:);

% 柱のフェイスがブレースの取り付き位置を越える方向では、地震時の
% 曲げをフェイス位置のある側の区間から採る。SS7計算編6.3.2のとおり、
% 分割した柱も一本の部材としての断面算定位置で検定する。
% 越えた長さは、柱脚では上側区間の柱脚側、柱頭では下側区間の柱頭側に
% 配分されている。上に柱が続く通し柱の柱頭は、上の柱の値のままとする。
is_last = imt(inm) == im_top;
for ilc = 1:numel(lcdir)
  switch lcdir(ilc)
    case PRM.LT
      continue
    case {PRM.EXP, PRM.EXN}
      lfcm = lf.columnx;
    case {PRM.EYP, PRM.EYN}
      lfcm = lf.columny;
  end
  ids = lfcm(ic_top,1) > 0;
  dfn0(inm(ids),5:6,ilc) = df0(im_top(ids),5:6,ilc);
  ids = lfcm(ic_base,2) > 0 & is_last;
  dfn0(inm(ids),11:12,ilc) = df0(im_base(ids),11:12,ilc);
end

return
end
