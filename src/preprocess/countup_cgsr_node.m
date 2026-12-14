function [idnode, idvofH, idvofB, idvoftw, idvoftf, idvofD, ...
  idvoft, istarget, isxdir_member, isydir_member] = countup_cgsr_node(com)
%countup_cgsr_node - 柱梁耐力比の対象節点と対象方向を数え上げる
%
%   [idnode, idvofH, idvofB, idvoftw, idvoftf, idvofD, idvoft, ...
%     istarget, isxdir_member, isydir_member] = countup_cgsr_node(com) は、
%   接続する柱・梁から検討方向と断面寸法の変数番号を求める。
%
%   入力引数:
%     com - 節点、部材、設計変数と検討対象の指定を持つ共通データ
%
%   出力引数:
%     idnode - 検討対象の節点番号 [1×ncgsr]
%     idvofH, idvofB, idvoftw, idvoftf - 梁寸法の変数 {ncgsr×2}
%     idvofD, idvoft - 柱寸法の変数 {ncgsr×1}
%     istarget - 節点のX・Y方向の検討対象 [ncgsr×2]
%     isxdir_member, isydir_member - 梁の方向を全部材へ展開 [nme×1]

% 共通定数
nme = com.nme;
nnode = com.nnode;
nstory = com.nstory;

% 共通配列
idm2n = get_cgsr_member_nodes(com.member);
idm2var = com.member.property.idvar;
idn2s = com.node.idstory;
mtype = com.member.property.type;
idmeg2m = com.member.girder.idme;
[isxdir_member, isydir_member] = expand_girder_direction_flags( ...
  nme, idmeg2m, com.member.girder.isxdir, com.member.girder.isydir);

% 旧形式の直接入力には材料と塑性断面係数が指定されていない。
section_type = com.member.property.section_type;
is_direct = section_type == PRM.SECPROP_DIRECT;
is_missing = is_direct;
if any(is_direct)
  idsec = com.member.property.idsec(is_direct);
  is_missing(is_direct) = com.section.property.idmaterial(idsec) == 0;
end

% S材とRC材が混在する節点。構造種別の混在はピン接合も含めて判定する。
is_rc = section_type == PRM.RCRS;
has_rc_member = false(nnode,1);
has_rc_member([com.member.property.idnode1(is_rc); ...
  com.member.property.idnode2(is_rc)]) = true;
has_s_member = false(nnode,1);
has_s_member([com.member.property.idnode1(~is_rc); ...
  com.member.property.idnode2(~is_rc)]) = true;

% 屋根面相当節点の方向別除外
is_roof = false(nnode, 2);
if has_table_field(com.node, 'is_roof')
  is_roof = com.node.is_roof;
end

% 対象節点の数え上げ
is_cgsr_node = false(nnode,1);
for istory=2:nstory-1
  is_cgsr_node(idn2s==istory) = true;
end
idnode = 1:nnode;
idnode = idnode(is_cgsr_node);
ncgsr = sum(is_cgsr_node);

% 計算の準備
immm = 1:nme;
istarget = false(ncgsr,2);
idvofH = cell(ncgsr,2);
idvofB = cell(ncgsr,2);
idvoftw = cell(ncgsr,2);
idvoftf = cell(ncgsr,2);
idvofD = cell(ncgsr,1);
idvoft = cell(ncgsr,1);

% 関係する変数の数え上げ
for icg = 1:ncgsr
  % 対象変数の特定
  in = idnode(icg);
  isconnected = any(idm2n==in,2);
  isxdir = isconnected & isxdir_member & mtype==PRM.GIRDER;
  isydir = isconnected & isydir_member & mtype==PRM.GIRDER;
  idmofxdir = immm(isxdir);
  idmofydir = immm(isydir);
  idmofc = immm(isconnected&mtype==PRM.COLUMN);

  % S材とRC材が混在する節点は除外
  if has_s_member(in) && has_rc_member(in)
    continue
  end

  % 柱または有効な梁が取り付かない節点は除外
  % 柱1本（上柱なし等）の中間階節点はSS7と同様に検討対象とする
  nmofc = length(idmofc);
  if (isempty(idmofxdir)&&isempty(idmofydir)) || nmofc < 1
    continue
  end
  % 接続柱がすべて直接入力の節点はSS7の検討対象に含まれない。
  % それ以外では、接続柱と各方向の梁の耐力が揃う方向を扱う。
  if all(is_direct(idmofc)) || any(is_missing(idmofc))
    continue
  end
  target_dir = [~isempty(idmofxdir) ~isempty(idmofydir)] & ...
    ~[any(is_missing(idmofxdir)) any(is_missing(idmofydir))];
  target_dir = target_dir & ~is_roof(in,:);
  if ~any(target_dir)
    continue
  end
  istarget(icg,:) = target_dir;
  idvofH{icg,1} = unique(idm2var(idmofxdir,1));
  idvofH{icg,2} = unique(idm2var(idmofydir,1));
  idvofB{icg,1} = unique(idm2var(idmofxdir,2));
  idvofB{icg,2} = unique(idm2var(idmofydir,2));
  idvoftw{icg,1} = unique(idm2var(idmofxdir,3));
  idvoftw{icg,2} = unique(idm2var(idmofydir,3));
  idvoftf{icg,1} = unique(idm2var(idmofxdir,4));
  idvoftf{icg,2} = unique(idm2var(idmofydir,4));
  idvofD{icg} = unique(idm2var(idmofc,1));
  idvoft{icg} = unique(idm2var(idmofc,2));
end

% 結果の整理
iskeep = any(istarget,2);
idnode = idnode(iskeep);
idvofH = idvofH(iskeep,:);
idvofB = idvofB(iskeep,:);
idvoftw = idvoftw(iskeep,:);
idvoftf = idvoftf(iskeep,:);
idvofD = idvofD(iskeep,:);
idvoft = idvoft(iskeep,:);
istarget = istarget(iskeep,:);
return
end
