function [secdim, ids] = apply_initial_brb_sections(secdim, com)
%apply_initial_brb_sections - 仮定断面の製品記号でBRBの製品行を決める
%
%   [secdim, ids] = apply_initial_brb_sections(secdim, com) は、
%   入力時に確定した製品記号を全フェーズの製品表と照合する。
%
%   入力引数:
%     secdim - 評価に用いる断面寸法とリスト内の行番号 [nsec×7]
%     com - 断面リストと仮定断面を含む共通データ
%
%   出力引数:
%     secdim - 入力の製品記号を反映した断面寸法 [nsec×7]
%     ids - 指定製品が製品表にない断面の番号 [件数×1]

ids = zeros(0, 1);
brace = com.section.brace;
initial = com.section.initial.brace;
if isempty(initial)
  return
end
for ib = reshape(find(brace.type == PRM.BRB), 1, [])
  k = find(strcmp(initial.name, brace.name{ib}), 1, 'last');
  if isempty(k)
    continue
  end
  isec = brace.idsec(ib);
  idlist = com.secmgr.idSectionList(isec);
  product = com.secmgr.secList.list{idlist};
  symbol = initial.dimension{k};
  rows = find(strcmp(product.symbol, symbol));
  if isempty(rows)
    ids(end+1, 1) = isec; %#ok<AGROW>
    if secdim(isec, PRM.MAPPED_SECDIM_SECTION) == 0 && ...
        brace.dimension(ib, 1) > 0
      secdim(isec, 1:2) = brace.dimension(ib, 1:2);
      % リスト内の製品にはまだ対応していない。
      secdim(isec, PRM.MAPPED_SECDIM_SLIST) = 0;
    end
    continue
  end
  % 同じ製品が複数のサブリストにある場合は元の割当を優先する。
  id = secdim(isec, PRM.MAPPED_SECDIM_SECTION);
  % 公称断面積表にない製品では、設計変数の初期値を製品から
  % 逆算しない。CHECKの評価時には実断面積を持つ指定行を使う。
  if id == 0 && isnan(product.Anominal(rows(1)))
    continue
  end
  if ~ismember(id, rows)
    id = rows(1);
  end
  secdim(isec, 1:4) = product.dimension(id, :);
  secdim(isec, PRM.MAPPED_SECDIM_SLIST) = idlist;
  secdim(isec, PRM.MAPPED_SECDIM_SECTION) = id;
end

return
end
