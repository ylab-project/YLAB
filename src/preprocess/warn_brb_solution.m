function warn_brb_solution(com, xvar, secdim, previous)
%warn_brb_solution - 保存解から選び直した製品を符号ごとに知らせる
%
%   warn_brb_solution(com, xvar, secdim, previous) は、前回の結果と
%   今回の検定製品を比較し、仮定断面の警告と合わせて表示する。
%
%   入力引数:
%     com      - 断面リストと仮定断面を含む共通データ
%     xvar     - 保存解の設計変数（製品区分ID、公称断面積 cm²）
%     secdim   - CHECKで検定する断面寸法と製品行
%     previous - 前回の結果欄の符号と品番（単独の保存解は空）
%
%   出力引数:
%     なし

brace = com.section.brace;
initial = com.section.initial.brace;
list = com.secmgr.secList;
for ib = reshape(find(brace.type == PRM.BRB), 1, [])
  name = brace.name{ib};
  isec = brace.idsec(ib);
  il = com.secmgr.idSectionList(isec);
  product = list.list{il};
  symbol = product.symbol{secdim(isec, PRM.MAPPED_SECDIM_SECTION)};
  vars = com.secmgr.idsec2var(isec, 1:2);
  % 設計変数だけでは前回のサブ番号は分からない。品番が一意に
  % 分かる場合だけ比較し、それ以外は製品区分の変更を調べる。
  rows = find(strcmp(previous(:, 1), name));
  msg = '';
  if isscalar(rows)
    if ~strcmp(previous{rows, 2}, symbol)
      msg = sprintf('前回の製品%sに代えて', previous{rows, 2});
    end
  elseif xvar(vars(1)) ~= secdim(isec, PRM.SECLIST_BRB_PRODUCT)
    msg = '指定の製品区分が候補にないため、';
  end
  if ~isempty(msg)
    msg = sprintf(['保存解の製品区分IDは%g、公称断面積は%g cm²です。' ...
      '%s%sを検定します'], xvar(vars(1)), xvar(vars(2)), msg, symbol);
  end

  k = find(strcmp(initial.name, name), 1, 'last');
  if ~isempty(k) && ~any(strcmp(product.symbol, initial.dimension{k}))
    if isempty(msg)
      msg = sprintf('保存解から選んだ%sを検定します', symbol);
    end
    throw_warn('List', 'BrbProductOutsideList', name, ...
      initial.dimension{k}, list.name{il}, ...
      ['指定製品は仮定断面欄にだけ示します。' msg]);
  elseif ~isempty(msg)
    throw_warn('List', 'BrbProductChanged', name, msg);
  end
end

return
end
