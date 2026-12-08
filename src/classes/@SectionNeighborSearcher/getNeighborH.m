function [Hup, Hdw] = getNeighborH(obj, Hcur, idvar, delta)
%getNeighborH - 公称せいHの近傍候補を寸法だけで取得する
%
%   [Hup, Hdw] = getNeighborH(obj, Hcur, idvar, delta) は、対象変数を
%   梁せいに使う全代表断面に共通する公称せいから近傍を選ぶ。上側は
%   昇順、下側は降順で、探索範囲の端を超える最初の候補まで含める。
%
%   入力引数:
%     obj   - SectionNeighborSearcherインスタンス
%     Hcur  - 現在の公称せい [mm]
%     idvar - 対象変数ID（空なら候補なし）
%     delta - 探索範囲 [mm]（省略時150）
%
%   出力引数:
%     Hup - 上側の候補寸法 [nup×1]
%     Hdw - 下側の候補寸法 [ndw×1]

if nargin == 3
  delta = 150;
end
Hup = zeros(0,1);
Hdw = zeros(0,1);
if isempty(idvar)
  return
end

% 対象変数を梁せいに使う全代表断面に共通する公称せいから選ぶ。
Hnset = obj.getNominalHofVar(idvar);
if isempty(Hnset)
  return
end

% 既存の探索範囲の端を含む候補まで選び、現在値を除く。
idx_current = find(Hnset==Hcur);
H_upper_limit = min(Hcur+delta,max(Hnset));
idx_candidates = find(Hnset>=H_upper_limit);
if ~isempty(idx_candidates)
  idx_upper = idx_candidates(1);
else
  idx_upper = length(Hnset);
end
idx_up_range = setdiff(idx_current:idx_upper,idx_current);
H_lower_limit = max(Hcur-delta,min(Hnset));
idx_candidates = find(Hnset<=H_lower_limit);
if ~isempty(idx_candidates)
  idx_lower = idx_candidates(end);
else
  idx_lower = 1;
end
idx_down_range = fliplr(setdiff(idx_lower:idx_current,idx_current));
Hup = Hnset(idx_up_range);
Hdw = Hnset(idx_down_range);

Hup = Hup(:);
Hdw = Hdw(:);

return
end