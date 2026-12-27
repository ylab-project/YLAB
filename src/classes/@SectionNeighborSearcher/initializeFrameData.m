function com = initializeFrameData(obj, com, options)
%initializeFrameData - 初期断面で柱の分割とブレースの接続を決める
%
%   com = initializeFrameData(obj, com, options) は、荷重を割り当てる
%   前に柱と梁の寸法から架構を確定する。座屈拘束ブレースがあれば
%   共通の材料を確認し、座屈長さの計算に使う関数と再利用のために
%   照合する寸法の位置を設定する。
%
%   入力引数:
%     obj     - 断面の近傍を探索するクラス
%     com     - 初期の設計変数と分割前の柱を持つ架構データ
%     options - 断面選定と部材端位置の設定
%
%   出力引数:
%     com - 初期断面で節点と部材の対応を確定した架構データ

% 通常のブレースでも柱の分割を判定する。判定に製品寸法は使わない。
secdim = obj.findNearestSectionFrame(com.design.variable.value, ...
  options, []);
com = update_frame_data(secdim, com, options);
if ~isempty(obj.idMapper_.idbrbs2slist)
  % 同じ材料変数を使う代表断面に共通の材料がない場合はここで止める。
  obj.standardAccessor_.getCurrentBrbProducts();

  % 構造階高の自動計算では同じ層の梁心の平均高さを使うため、
  % 全梁のせい（S梁は第1列、RC梁は第2列）を照合する。
  % 柱は第1列と、構面方向により柱幅に使うRC柱の第2列も照合する。
  idg = com.section.girder.idsec(:);
  idc = com.section.column.idsec(:);
  stype = com.section.property.type(:);
  obj.idBrbLengthDim = [idg + com.nsec * (stype(idg) == PRM.RCRS); ...
    idc; idc(stype(idc) == PRM.RCRS) + com.nsec];

  % 断面管理から自身への参照を避け、積算データも保持しない。
  com0 = rmfield(com, {'secmgr', 'steel_cost'});
  obj.brbLength_ = @(sd, opt) calc_brb_length(sd, com0, opt);
end

return
end

function lengths = calc_brb_length(secdim, com, options)
%calc_brb_length - 候補の断面別に最大座屈長さを求める
%
%   lengths = calc_brb_length(secdim, com, options) は、柱と梁の
%   寸法に合わせて節点位置を更新し、各断面の最大座屈長さを求める。
%
%   入力引数:
%     secdim  - 候補の断面寸法 [nsec×7] (mm)
%     com     - 準備計算で柱の分割を確定した架構データ
%     options - 解析方法と部材端位置の設定
%
%   出力引数:
%     lengths - 鉛直ブレースの断面別の最大座屈長さ [nsec×1] (mm)

% LSFRの探索中だけ準備計算の分割を保ち、座標は候補ごとに更新する。
com = update_frame_data(secdim, com, options, strcmp(options.exemode, ...
  'OPT') && is_lsfr_phase(options));
lm = calc_brace_buckling_length(com, secdim, options);
idsec = com.section.brace.idsec(com.member.brace.idsecb);
lengths = accumarray(idsec, lm, [com.nsec 1], @max, 0);

return
end
