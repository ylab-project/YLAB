function text = fmt_inertia_cm4(value)
%fmt_inertia_cm4 - 剛性表の原断面の断面二次モーメントを表示する
%
%   text = fmt_inertia_cm4(value) は、梁・柱剛性表のIoをcm4に換算し、
%   SS7出力編A.9に従って表示桁で切り上げる。
%
%   入力引数:
%     value - 原断面の断面二次モーメント (mm4)
%
%   出力引数:
%     text - 剛性表のIo欄に出力する文字列

% 固定小数では小数2桁から順に、切り上げた値が7文字に収まる桁を使う。
for ndec = 2:-1:0
  scaled = round(value / 10^(4 - ndec), 9);
  text = sprintf('%.*f', ndec, ceil(scaled) / 10^ndec);
  if length(text) <= 7
    return
  end
end

% 整数で8桁以上なら、有効数字4桁で切り上げて指数表記する。
scale = 10^(floor(log10(value)) - 3);
scaled = round(value / scale, 9);
text = sprintf('%.3E', ceil(scaled) * scale / 1e4);

return
end
