function cbs = calc_column_base_section(secdim, section, column_base_list)
%calc_column_base_section - 柱断面に対応する柱脚断面を選ぶ
%
%   cbs = calc_column_base_section(secdim, section, column_base_list)
%   は、柱径に最も近い製品の回転剛性と基礎柱の幅を返す。
%   剛性指定の場合は入力した回転剛性をそのまま使う。
%
%   入力引数:
%     secdim           - 対象の断面寸法 [nsec×7]
%     section          - 柱断面と柱脚断面
%     column_base_list - 柱脚リスト
%
%   出力引数:
%     cbs - 柱脚断面ごとの選定結果
%       stiff - 回転剛性 [nseccb×1] (N･mm/rad)
%       id    - 柱脚リストの製品番号 [1×nseccb]（剛性指定は0）
%       Df    - 基礎柱の幅 [nseccb×1] (mm)

column_base = section.column_base;
Dcb = secdim(section.column.idsec(column_base.idsecc), 1);
nseccb = length(column_base.type);
cbs.stiff = column_base.property;
cbs.id = zeros(1, nseccb);
cbs.Df = zeros(nseccb, 1);

% 柱脚リストを指定した断面だけ、柱径に応じて製品を選ぶ。
for i = 1:nseccb
  if column_base.type(i) ~= PRM.CB_LIST
    continue
  end
  idlist = column_base.idlist(i);
  [~, idcb_] = min(abs(column_base_list(idlist).D - Dcb(i)));
  cbs.stiff(i) = column_base_list(idlist).kbs(idcb_);
  cbs.id(i) = idcb_;
  cbs.Df(i) = column_base_list(idlist).Df(idcb_);
end

return
end

