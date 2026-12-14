function label = joint_label(value)
%joint_label - 柱・梁の端部の回転剛性を剛性表の結合欄に表示する
%
%   label = joint_label(value) は、ピン・剛接または回転ばね定数を
%   表示する。ばね定数はkN・m/radで小数第1位まで表示する。
%
%   入力引数:
%     value - 端部の回転剛性 (N・mm/rad)
%
%   出力引数:
%     label - 表示文字列

switch value
  case PRM.PIN
    label = 'ピン';
  case PRM.FIX
    label = '剛接';
  otherwise
    label = regexprep(sprintf('%.1f',value*1e-6),'\.0$','');
end

return
end
