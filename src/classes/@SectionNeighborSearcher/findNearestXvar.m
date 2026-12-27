function [xlist, mapping_info] = findNearestXvar(obj, sdlist, ...
  options, initial_guess)
%findNearestXvar - 代表断面と変数の対応を使って設計変数を求める
%
%   [xlist, mapping_info] = findNearestXvar(obj, sdlist, options,
%   initial_guess) は、各形状の代表断面を候補間で同じ順序で取り出す。
%   基点がある場合は製品行が変わった代表断面に属する変数を更新する。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     sdlist - 断面寸法と製品行 [nsec×7×nlist]
%     options - 断面選定の条件
%     initial_guess - 基点の設計変数と選定断面（.x、.secdim）。省略可
%
%   出力引数:
%     xlist - 候補ごとの設計変数 [nlist×nxvar]
%     mapping_info - 基点から再利用した断面と変数の数

mapper = obj.idMapper_;
nlist = size(sdlist, 3);
if nargin >= 4 && ~isempty(initial_guess)
  % いずれかの候補で変わった代表断面を、全候補で同じ順に処理する。
  ids = mapper.idsrep2sec;
  cols = [PRM.MAPPED_SECDIM_SLIST PRM.MAPPED_SECDIM_SECTION];
  initial_section_ids = initial_guess.secdim(ids, cols);
  changed_srep = any(sdlist(ids, cols, :) ~= initial_section_ids, [2 3]);
  vars = mapper.idsrep2var(changed_srep, :);
  recalculate_variable = false(1, mapper.nxvar);
  recalculate_variable(vars(vars > 0)) = true;
  xlist = repmat(initial_guess.x(:)', nlist, 1);
else
  recalculate_variable = true(1, mapper.nxvar);
  xlist = zeros(nlist, mapper.nxvar);
end

% 同じ形状を使う代表断面を選ぶ。第3次元の候補順は変えない。
xlist = obj.findNearestXvarofWfs(sdlist(mapper.idrepwfs2sec, :, :), ...
  xlist, options, recalculate_variable);
xlist = obj.findNearestXvarofHss(sdlist(mapper.idrephss2sec, :, :), ...
  xlist, options, recalculate_variable);
xlist = obj.findNearestXvarofBrb(sdlist(mapper.idrepbrbs2sec, :, :), ...
  xlist, options, recalculate_variable);
xlist = obj.findNearestXvarofHsr(sdlist(mapper.idrephsr2sec, :, :), ...
  xlist, options, recalculate_variable);
shape = mapper.idsec2shape;
is_bsteel = shape == PRM.BWFS | shape == PRM.BHSS | shape == PRM.BHSR;
xlist = obj.findNearestXvarofBraceSteel(sdlist, is_bsteel, xlist, ...
  recalculate_variable);

if nargout >= 2
  mapping_info.num_section_rows = size(sdlist, 1);
  mapping_info.num_reused_section_rows = 0;
  if nargin >= 4 && ~isempty(initial_guess)
    idsec2srep = mapper.idsec2srep;
    ids = idsec2srep(idsec2srep > 0);
    mapping_info.num_reused_section_rows = size(sdlist, 1) - ...
      nnz(changed_srep(ids));
  end
  mapping_info.num_variables = mapper.nxvar;
  mapping_info.num_reused_variables = sum(~recalculate_variable);
  mapping_info.num_recomputed_variables = sum(recalculate_variable);
end

return
end
