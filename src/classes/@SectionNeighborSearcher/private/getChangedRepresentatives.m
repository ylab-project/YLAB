function changed_srep = getChangedRepresentatives(obj, xvar, initial_guess)
%getChangedRepresentatives - 設計変数の変更が影響する代表断面を求める
%
%   changed_srep = getChangedRepresentatives(obj, xvar, initial_guess) は、
%   直前の選定時から値が変わった変数を使う代表断面をすべて真にする。
%
%   入力引数:
%     obj           - 断面の近傍を探索するクラス
%     xvar          - 設計変数（行または列ベクトル）
%     initial_guess - 直前の設計変数と選定断面（.x、.secdim）
%
%   出力引数:
%     changed_srep - 選び直す代表断面を示す論理配列 [nsrep×1]

id_mapper = obj.idMapper_;
changed_variable = xvar(:) ~= initial_guess.x(:);
changed_srep = false(id_mapper.nsrep, 1);
idvar2srep = id_mapper.idvar2srep;
for idvar = find(changed_variable)'
  changed_srep(idvar2srep{idvar}) = true;
end

return
end
