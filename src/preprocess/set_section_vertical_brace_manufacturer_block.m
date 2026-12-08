function [section_brace, design_variable] = ...
  set_section_vertical_brace_manufacturer_block(dbc, com)
%set_section_vertical_brace_manufacturer_block - メーカー製ブレース読込
%
%   [section_brace, design_variable] = ...
%     set_section_vertical_brace_manufacturer_block(dbc, com) は、
%   「鉛直ブレース断面（メーカー製品）」を読み込み、断面符号ごとの断面
%   リストと設計変数番号を返す。「設計変数」にない変数名は、固定の変数
%   として設計変数へ追加する。
%
%   入力引数:
%     dbc - 入力データブロックの読込オブジェクト
%     com - 断面リストと設計変数を持つ共通オブジェクト
%
%   出力引数:
%     section_brace   - 鉛直ブレース断面の表（1行が1断面符号）
%     design_variable - 変数を追加した設計変数の表

% 計算の準備
data = dbc.get_data_block('鉛直ブレース断面（メーカー製品）');
n = size(data,1);
design_variable = com.design.variable;

% 断面符号
section_name = cell(n,1);
for i=1:n
  section_name{i} = tochar(data{i,1});
end

% 断面リスト
section_list_name = cell(n,1);
id_section_list = zeros(n,1);
type = zeros(n,1);
type_name = cell(n,1);
for i=1:n
  section_list_name{i} = tochar(data{i,2});
  idsl = find(strcmp(com.sectionList.name, section_list_name{i}), 1);
  if isempty(idsl)
    throw_err('IO', 'SectionListNotFound', section_list_name{i}, ...
      '鉛直ブレース断面（メーカー製品）', ['符号: ' section_name{i}]);
  end
  id_section_list(i) = idsl;
  type(i) = com.sectionList.section_type(idsl);
  type_name(i) = com.sectionList.section_type_name(idsl);
end

% 設計変数番号
mvar = PRM.MAX_NSVAR;
variable = cell(n,mvar);
idvar = zeros(n,mvar);
nvar = com.nvar;
nvrows = sum(~isnan(design_variable.isvar));
for i=1:n
  ndvar = PRM.nvar_of_section_type(type(i));
  cdata = data(i,3:(2+ndvar));
  variable(i,1:ndvar) = tochar(cdata);
  for j=1:ndvar
    idvar_ = find_design_variable_id(design_variable, variable{i,j});
    if isempty(idvar_)
      % 変数追加
      nvrows = nvrows+1;
      design_variable = ensure_design_variable_capacity( ...
        design_variable, nvrows);
      nvar = nvar+1;
      design_variable.name{nvrows} = variable{i,j};
      design_variable.isvar(nvrows) = false;
      design_variable.idvar(nvrows) = nvar;
      idvar_ = nvar;
    end
    idvar(i,j) = idvar_(1);
  end
end

% 寸法指定（断面リストから取得するためゼロで初期化）
dimension = zeros(n,mvar);

% 結果の保存
name = section_name;
A = zeros(n,1);
E = zeros(n,1);
unit_weight = zeros(n,1);
ir = zeros(n,1);    % 回転半径
lmbe = zeros(n,1);  % 有効細長比
tctype = zeros(n,1);
tctype(1:n) = PRM.BRACE_TENSION_COMPRESSION;
section_brace = table(name, id_section_list, type_name, type, tctype, ...
  idvar, A, E, unit_weight, ir, lmbe, dimension);

return
end
