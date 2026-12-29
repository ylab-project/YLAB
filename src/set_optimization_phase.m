function options = set_optimization_phase(com, options, idtrial, idphase)
%set_optimization_phase - 試行とフェーズを設定し候補と上下限を更新する
%
%   options = set_optimization_phase(com, options, idtrial, idphase)
%   は、計算条件と断面管理で同じフェーズの候補を使うようにする。
%
%   入力引数:
%     com - 断面管理を含む共通データ
%     options - 切替前の計算条件
%     idtrial - 試行番号
%     idphase - フェーズ番号
%
%   出力引数:
%     options - 試行番号とフェーズ番号を反映した計算条件

options.idtrial = idtrial;
options.idphase = idphase;
com.secmgr.idphase = idphase;

return
end
