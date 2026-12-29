function validateargs(options)
%validateargs - 実行に必要なパスと計算条件を検証する
%
%   validateargs(options) は、検証の失敗を入力エラーとして通知する。
%
%   入力引数:
%     options - 計算条件を格納したCommonOption
%
%   出力引数:
%     なし

try
  options.validate();
catch ME
  throw_err('Input', 'InvalidOptions', sprintf( ...
    'オプション値の検証に失敗しました: %s', ME.message));
end

return
end
