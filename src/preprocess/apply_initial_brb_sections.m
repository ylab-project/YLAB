function secdim = apply_initial_brb_sections(secdim, com, options)
%apply_initial_brb_sections - 仮定断面の製品記号でBRBの製品行を決める
%
%   secdim = apply_initial_brb_sections(secdim, com, options) は、
%   指定製品を全フェーズから取得する。OPTの選定対象外の製品は
%   入力の仮定断面とフェーズ1の候補から選ぶ。
%
%   入力引数:
%     secdim - 評価に用いる断面寸法とリスト内の行番号 [nsec×7]
%     com - 断面リストと仮定断面を含む共通データ
%     options - 出力時の実行条件（初期値の設定時は省略）
%
%   出力引数:
%     secdim - 入力の製品記号を反映した断面寸法 [nsec×7]

brace = com.section.brace;
initial = com.section.initial.brace;
if isempty(initial)
  return
end
initial_secdim = [];
for ib = reshape(find(brace.type == PRM.BRB), 1, [])
  k = find(strcmp(initial.name, brace.name{ib}), 1, 'last');
  if isempty(k)
    continue
  end
  isec = brace.idsec(ib);
  idlist = com.secmgr.idSectionList(isec);
  product = com.secmgr.secList.list{idlist};
  symbol = initial.dimension{k};
  rows = find_brb_product_rows(product, symbol, brace.name{ib});
  if isempty(rows)
    if nargin >= 3 && strcmp(options.exemode, 'OPT') && ...
        com.secmgr.idphase ~= 1
      % 他のフェーズで終えた場合だけ、入力から柱・梁を含めて
      % 選び直す。全符号の座屈長さを同じ架構で求める。
      if isempty(initial_secdim)
        idphase = com.secmgr.idphase;
        com.secmgr.idphase = 1;
        initial_secdim = com.secmgr.findNearestSection( ...
          com.design.variable.value, options);
        com.secmgr.idphase = idphase;
      end
      secdim(isec, :) = initial_secdim(isec, :);
    elseif secdim(isec, PRM.MAPPED_SECDIM_SECTION) == 0 && ...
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
