function xini = extract_initial_design_value(com, options)
%extract_initial_design_value - 設計変数の初期値を抽出する
%
%   xini = extract_initial_design_value(com, options) は、入力CSVの
%   仮定断面を解析し、断面マネージャの設計変数形式へ変換する。
%
%   入力引数:
%     com     - 共通オブジェクト
%     options - 最適化オプション
%
%   出力引数:
%     xini - 設計変数の初期値ベクトル

% 共通配列
inisecg = com.section.initial.girder;   % 入力梁断面テーブル
inisecc = com.section.initial.column;   % 入力柱断面テーブル
inisecb = com.section.initial.brace;    % 入力ブレース断面テーブル
secg = com.section.girder;              % 梁断面グループ
secc = com.section.column;              % 柱断面グループ
secb = com.section.brace;               % ブレース断面グループ
secdim = com.secmgr.dimension;          % 入力の断面寸法
secdim(:, PRM.MAPPED_SECDIM_SECTION) = 0;   % 製品行は仮定断面で確定
idsg2s = secg.idsec;                    % 梁グループ→断面マネージャID
idsc2s = secc.idsec;                    % 柱グループ→断面マネージャID
idsb2s = secb.idsec;                    % ブレース→断面マネージャID

is_brb = com.secmgr.idsec2stype == PRM.BRB;
if any(is_brb)
  % 仮定製品の指定がない断面には入力の材料・目標面積を使う。
  ids = find(is_brb);
  secdim(ids, PRM.MAPPED_SECDIM_SLIST) = com.secmgr.idSectionList(ids);
  vars = com.secmgr.idsec2var(ids, 1:2);
  secdim(ids, 1:2) = reshape(com.design.variable.value(vars), [], 2);
  secdim = apply_initial_brb_sections(secdim, com);
end
if isempty(inisecc) || isempty(inisecg)
  xini = [];
  if any(is_brb)
    reps = com.secmgr.idrepbrbs2sec;
    xini = com.secmgr.neighborSearcher.findNearestXvarofBrb( ...
      secdim(reps, :), com.design.variable.value, options);
  end
  return
end

% 柱断面の初期値設定
% 入力テーブルの各行について、対応する柱断面グループを特定し寸法を設定
nc = size(inisecc,1);
for i=1:nc
  idsc = find_initial_section_id(secc, inisecc.full_name{i}, ...
    inisecc.idstory(i), '柱断面');
  ids = idsc2s(idsc);
  switch secc.type(idsc)
    case PRM.HSS
      % 角形鋼管: □-H×B×t1×t2 → [H, t1] を設計変数として抽出
      sss = sscanf(inisecc.dimension{i},'□-%fx%fx%fx%f');
      secdim(ids,1:2) = sss([1 3]);
    case {PRM.CWFS, PRM.CWFSI}
      % H形鋼柱: 梁と同じ登録形状から [H, B, tw, tf] を抽出する。
      % Y方向強軸（I）でも寸法の順序は入れ替えない
      secdim(ids,1:4) = parse_h_dimension(inisecc.dimension{i});
  end
end

% 梁断面の初期値設定
% 入力テーブルの各行について、対応する梁断面グループを特定し寸法を設定
ng = size(inisecg,1);
for i=1:ng
  idsg = find_initial_section_id(secg, inisecg.full_name{i}, ...
    inisecg.idstory(i), '梁断面');
  ids = idsg2s(idsg);
  switch secg.type(idsg)
    case PRM.WFS
      % H形鋼: 登録形状から [H, B, tw, tf] を抽出
      secdim(ids,1:4) = parse_h_dimension(inisecg.dimension{i});
  end
end

% ブレース断面の初期値設定
% 入力テーブルの各行について、対応するブレース断面グループを特定し、
% 寸法を設定する。
nb = size(inisecb,1);
ininames = inisecb.name;
name = secb.name;
for i=1:nb
  idsb = find(matches(name, ininames{i}));
  ids = idsb2s(idsb);
  switch secb.type(idsb)
    case {PRM.HSR, PRM.BHSR}
      % 円形鋼管: 記号-Dxt → [D, t] を抽出
      ch = inisecb.dimension{i};
      numstr = ch(find(ch == '-', 1)+1:end);
      sss = sscanf(numstr, '%fx%f');
      secdim(ids,1:2) = sss(1:2);
    case {PRM.HSS, PRM.BHSS}
      % 角形鋼管: 記号-DxDxtxr → [D, t] を抽出
      ch = inisecb.dimension{i};
      numstr = ch(find(ch == '-', 1)+1:end);
      sss = sscanf(numstr, '%fx%fx%fx%f');
      secdim(ids,1:2) = sss([1 3]);
    case {PRM.WFS, PRM.BWFS}
      % H形鋼: 登録形状から [H, B, tw, tf] を抽出
      secdim(ids,1:4) = parse_h_dimension(inisecb.dimension{i});
    case PRM.TB
      % 引張ブレース: 読み込み時に dimension 確定済み
  end
end

% 指定製品の寸法から探索用の初期値を求める。
xini = com.secmgr.findNearestXvar(secdim, options);

return
end

function idsection = find_initial_section_id(section_table, full_name, ...
  idstory, section_kind)
%find_initial_section_id - 仮定断面に対応する断面行を取得する
%
%   idsection = find_initial_section_id(section_table, full_name, ...
%     idstory, section_kind) は、符号と階・層に対応する内部IDが
%   一致する行を返す。
%
%   入力引数:
%     section_table - full_nameとidstoryを持つ断面テーブル
%     full_name     - 仮定断面の符号
%     idstory       - 仮定断面の階・層に対応する内部ID
%     section_kind  - エラー表示用の断面種別
%
%   出力引数:
%     idsection - 対応する断面行番号

% (full_name, idstory)の一意性は断面表確定時に
% validate_section_identityが保証済みのため、未検出だけを検査する
is_match = strcmp(section_table.full_name, full_name) & ...
  section_table.idstory == idstory;
idsection = find(is_match, 1);
if isempty(idsection)
  error('YLAB:Input:InitialSectionNotFound', ...
    '%s%sが層番号%gに見つかりません', section_kind, ...
    full_name, idstory);
end

return
end

function hdim = parse_h_dimension(ch)
%parse_h_dimension - H形鋼の登録形状からH・B・tw・tfを取り出す
%
%   hdim = parse_h_dimension(ch) は、'H-400x200x8x13' のように記号と
%   寸法を'-'で区切った登録形状から先頭の4寸法を返す。記号はH・SH・
%   HY・BHなどの英字を受け付け、5番目のフィレット半径は読み飛ばす。
%
%   入力引数:
%     ch - 登録形状の文字列
%
%   出力引数:
%     hdim - [H, B, tw, tf]

tokens = regexp(ch, '^[A-Za-z]+-(.+)$', 'tokens');
if isempty(tokens)
  throw_err('Input', 'InvalidSectionFormat', ch);
end
sss = sscanf(tokens{1}{1}, '%fx%fx%fx%fx%f');
if numel(sss) < 4
  throw_err('Input', 'InvalidSectionDimension', ch);
end
hdim = sss(1:4)';

return
end
