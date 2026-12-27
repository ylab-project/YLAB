function [do_lsfr, first_lsfr] = is_lsfr_phase(options)
%is_lsfr_phase - 現在のフェーズでLSFRを使うか判定する
%
%   [do_lsfr, first_lsfr] = is_lsfr_phase(options) は、探索方法と
%   フェーズ番号から判定する。実行モードは呼び出し元で判定する。
%
%   入力引数:
%     options - 探索方法と現在のフェーズ番号を持つ共通オプション
%
%   出力引数:
%     do_lsfr    - 現在のフェーズがLSFRなら真
%     first_lsfr - LSFRの開始フェーズ番号。LSFRを使わない場合はNaN

first_lsfr = get_first_lsfr_phase(options.algorithm);
do_lsfr = options.idphase >= first_lsfr;

return
end
