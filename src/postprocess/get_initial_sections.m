function secdim = get_initial_sections(com, options)
%get_initial_sections - 結果CSVの仮定断面と保存解のない検定の断面を選ぶ
%
%   secdim = get_initial_sections(com, options) は、指定された製品を
%   優先する。最適化で選定対象外の製品はフェーズ1の候補から選ぶ。
%
%   入力引数:
%     com - 架構、断面リストと入力の仮定断面
%     options - 出力時の計算条件
%
%   出力引数:
%     secdim - 製品行を含む仮定断面 [nsec×7]

secmgr = com.secmgr;
xvar = com.design.variable.value;
secdim = secmgr.findNearestSection(xvar, options);
[secdim, ids] = apply_initial_brb_sections(secdim, com);
if isempty(ids) || ~strcmp(options.exemode, 'OPT') || secmgr.idphase == 1
  return
end

% 柱・梁も含めて選び直し、同じ架構で全符号の座屈長さを求める。
idphase = secmgr.idphase;
secmgr.idphase = 1;
initial = secmgr.findNearestSection(xvar, options);
secmgr.idphase = idphase;
secdim(ids, :) = initial(ids, :);

return
end
