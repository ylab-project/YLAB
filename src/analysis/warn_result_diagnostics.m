function warn_result_diagnostics(com, result)
%warn_result_diagnostics - resultへ保持した解析診断を警告する
%
%   warn_result_diagnostics(com, result) は、解析中には発行せず
%   resultへ保持した診断情報を、結果の出力時にまとめて警告する。
%   採用されなかった候補の警告は出さない。
%
%   入力引数:
%     com    - 共通データ構造体
%     result - 解析結果構造体
%              (ignored_momentとminresを参照)
%
%   出力引数:
%     なし

warn_ignored_rotational_moments(result.ignored_moment, com.node, ...
  com.loadcase.name);
warn_minres_recovery(result.minres);

return
end
