function phase = get_optimization_phases(com, options)
%get_optimization_phases - 1試行で探索するフェーズ番号を返す
%
%   phase = get_optimization_phases(com, options) は、最後の候補を
%   加えた後も同じ候補で再探索し、指定された上限までに制限する。
%
%   入力引数:
%     com - 断面リストを含む共通データ
%     options - 最大フェーズ数を含む計算条件
%
%   出力引数:
%     phase - 探索順のフェーズ番号 [1×フェーズ数]

max_idphase = min(options.maxphase, com.sectionList.getMaxIdPhase() + 1);
phase = 1:max_idphase;

return
end
