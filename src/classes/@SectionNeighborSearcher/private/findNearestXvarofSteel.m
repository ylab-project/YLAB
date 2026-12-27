function xlist = findNearestXvarofSteel(obj, sdlist, xlist0, shape, ...
  recalculate_variable)
%findNearestXvarofSteel - H形鋼と角形鋼管の設計変数を求める
%
%   xlist = findNearestXvarofSteel(obj, sdlist, xlist0, shape,
%   recalculate_variable) は、変数を共有する代表断面の寸法との
%   絶対差の平均が最小になる規格値を候補ごとに選ぶ。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     sdlist - 対象形状の代表断面寸法（mm）[nrep×ndim×nlist]
%     xlist0 - 更新前の設計変数。空なら0で初期化する
%     shape - H形鋼（WFS）または角形鋼管（HSS）
%     recalculate_variable - 更新する変数の論理配列 [1×nxvar]
%
%   出力引数:
%     xlist - 寸法を設定した設計変数 [nlist×nxvar]

mapper = obj.idMapper_;
accessor = obj.standardAccessor_;
nlist = size(sdlist, 3);
if isempty(xlist0)
  xlist = zeros(nlist, mapper.nxvar);
else
  xlist = reshape(xlist0, nlist, []);
end
if shape == PRM.WFS
  vars = {mapper.idH2var, mapper.idB2var, mapper.idtw2var, ...
    mapper.idtf2var};
else
  vars = {mapper.idD2var, mapper.idt2var};
end
for j = 1:numel(vars)
  ids = vars{j};
  vars{j} = ids(recalculate_variable(ids));
end
if all(cellfun(@isempty, vars))
  return
end

% 代表断面番号を対象形状の行番号に変換する。別の形状は0とする。
rows = zeros(mapper.nsrep, 1);
rows(mapper.idsrep2shape == shape) = 1:size(sdlist, 1);
idvar2srep = mapper.idvar2srep;
valid = mapper.isVarofSlist;
for il = 1:mapper.nlist
  if accessor.getSectionType(il) ~= shape
    continue
  end
  if shape == PRM.WFS
    dims = {accessor.getNominalH(il), accessor.getNominalB(il), ...
      accessor.getStandardTw(il), accessor.getStandardTf(il)};
  else
    dims = {accessor.getStandardD(il), accessor.getStandardT(il)};
    if isempty(dims{1})
      throw_err('List', 'NoHssCandidate', il);
    end
  end

  % 同じ規格値と代表断面の対応を全候補に使い、代表断面間だけで平均する。
  for j = 1:min(numel(vars), size(sdlist, 2))
    ids = vars{j};
    values = dims{j}(:);
    for iv = reshape(ids(valid(ids, il)), 1, [])
      group = rows(idvar2srep{iv});
      group = group(group > 0);
      if isempty(group)
        continue
      end
      target = reshape(sdlist(group, j, :), 1, [], nlist);
      [~, k] = min(mean(abs(values - target), 2), [], 1);
      xlist(:, iv) = values(k(:));
    end
  end
end

return
end
