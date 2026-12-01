function [vup, vdw, upsec, dwsec, idvartarget] = getNeighborWfsThick( ...
  obj, xvar, idvar, twortf, options)
%getNeighborWfsThick - H形鋼の板厚の上下候補を取得する
%
%   [vup, vdw, upsec, dwsec, idvartarget] = ...
%     getNeighborWfsThick(obj, xvar, idvar, twortf, options) は、
%   ウェブ厚またはフランジ厚の上下候補と対応する断面を返す。
%
%   入力引数:
%     obj - 断面の近傍を探索するクラス
%     xvar - 現在の設計変数 [1×nx]
%     idvar - 変更する設計変数の番号（空なら候補なし）
%     twortf - 板厚の種別（'tw': ウェブ厚、'tf': フランジ厚）
%     options - 寸法差の許容値を含むオプション
%
%   出力引数:
%     vup, vdw - 上下の板厚候補 [mm]（候補なしの場合は空）
%     upsec, dwsec - 上下の候補値を選んだ断面寸法 [1×4]
%     idvartarget - 対応する断面の設計変数番号 [nsec×4]

vup = zeros(0, 1);
vdw = zeros(0, 1);
upsec = [];
dwsec = [];
idvartarget = [];
xvar = xvar(:)';

% H形鋼断面の設計変数の番号を取得
idsec2var = obj.idMapper_.idsec2var;
idsec2shape = obj.idMapper_.idsec2shape;
idwfs2x = idsec2var(idsec2shape == PRM.WFS, 1:4);

if isempty(idvar)
  return
end

% ウェブ厚かフランジ厚かに応じて評価する列を選ぶ。
switch twortf
  case 'tw'
    tid = PRM.SECDIM_WFS_TW;
  case 'tf'
    tid = PRM.SECDIM_WFS_TF;
end

if all(idwfs2x(:, tid) ~= idvar)
  return
end

idslist = obj.idMapper_.getIdSlistofVar(idvar);
if isempty(idslist)
  return
end

% リスト順に断面寸法を結合し、同じ寸法の行も残す。
dims = cell(numel(idslist), 1);
for i = 1:numel(idslist)
  dims{i} = obj.standardAccessor_.getSectionDimension(idslist(i));
end
secdimlist = vertcat(dims{:});

% 設計変数を共有するH形鋼断面を取り出す。
idwfs = obj.idvar2wfsCell_{idvar};
secwfs = xvar(idwfs2x(idwfs, :));
nsec = size(secwfs, 1);
idvartarget = idsec2var(idwfs, :);

% サイズアップ・ダウン断面の検索
upsec = zeros(nsec, 4);
dwsec = zeros(nsec, 4);
for id = 1:nsec
  [upsec_, dwsec_] = SectionNeighborSearcher.findUpDownWfsThick(...
    secwfs(id, :), twortf, secdimlist, options);
  if isempty(upsec_)
    upsec_ = secwfs(id, 1:4);
  end
  upsec(id, :) = upsec_(1:4);
  if isempty(dwsec_)
    dwsec_ = secwfs(id, 1:4);
  end
  dwsec(id, :) = dwsec_(1:4);
end

% 共有する変数では上側の最大値、下側の最小値を採る。
[vup, id] = max(upsec(:, tid));
upsec = upsec(id, :);
[vdw, id] = min(dwsec(:, tid));
dwsec = dwsec(id, :);
if vup == xvar(idvar)
  vup = zeros(0, 1);
end
if vdw == xvar(idvar)
  vdw = zeros(0, 1);
end

return
end