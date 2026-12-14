function idphase = get_first_lsfr_phase(algorithm)
%get_first_lsfr_phase - 探索方法からLSFRの開始フェーズ番号を返す
%
%   idphase = get_first_lsfr_phase(algorithm) は、LSFR単独では1、
%   LSRに続いてLSFRを実行する場合は2を返す。
%
%   入力引数:
%     algorithm - 探索方法
%
%   出力引数:
%     idphase - 最初のLSFRフェーズ番号。LSFRを実行しない場合はNaN

switch algorithm
  case 'LSFR'
    idphase = 1;
  case 'LSR_LSFR'
    idphase = 2;
  otherwise
    idphase = nan;
end

return
end
