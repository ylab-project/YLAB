classdef SectionListHandler < handle
  %SectionListHandler 断面リストの候補断面表を保持するクラス
  %   断面リスト名ごとに、入力ブロック「断面リスト」の各行（サブリスト）
  %   が指定するリストファイルの候補行を読み込み、同じ断面リスト名の行を
  %   入力順に縦へ連結した候補断面表を保持します。材料、コスト係数、
  %   コスト定数、フェーズ番号、タイプの絞込み条件はサブリスト単位で持ち、
  %   候補断面表の各行は idsublist で自分のサブリストを指します。
  %
  %   SectionListHandler プロパティ:
  %     listdir               - リストファイルの格納ディレクトリ
  %     name                  - 断面リスト名 {nlist×1}
  %     section_type          - 断面種別 [nlist×1]
  %     section_type_name     - 鉄骨形状名 {nlist×1}
  %     list                  - 候補断面表（table）{nlist×1}
  %     dimension_array       - 候補断面の寸法配列 {nlist×1}
  %     dimension_value_array - フェーズ別の寸法値の集合 {nlist×1}
  %     idsublist             - 候補断面→サブリスト {nlist×1}
  %     idmaterial            - サブリストの材料ID [nsublist×1]
  %     isSN                  - サブリストの材料がSN材か [nsublist×1]
  %     cost_factor           - サブリストのコスト係数 [nsublist×1]
  %     cost_constant         - サブリストのコスト定数 [nsublist×1]
  %     design_stress_factor  - サブリストの設計応力係数 [nsublist×1]
  %     idphase               - サブリストのフェーズ番号 [nsublist×1]
  %     type_name             - サブリストのタイプ絞込み条件 {nsublist×1}
  %
  %   SectionListHandler メソッド:
  %     registerList       - 断面リストブロックの各行を読み込む
  %     getDimension       - フェーズ内の候補断面の寸法配列を取得
  %     getDimensionValues - フェーズ内の寸法値の集合を取得
  %     getMaxIdPhase      - フェーズ番号の最大値を取得
  %
  %   参考:
  %     SectionManager, SectionStandardAccessor

  properties
    listdir               % リストファイルの格納ディレクトリ
    name                  % 断面リスト名 {nlist×1}
    section_type_name     % 鉄骨形状名 {nlist×1}
    section_type          % 断面種別 [nlist×1]
    list                  % 候補断面表（table）{nlist×1}
    dimension_array       % 候補断面の寸法配列 {nlist×1}
    dimension_value_array % フェーズ別の寸法値の集合 {nlist×1}
    idsublist             % 候補断面→サブリスト {nlist×1}、各[ncand×1]
    idmaterial            % サブリストの材料ID [nsublist×1]
    isSN                  % サブリストの材料がSN材か [nsublist×1]
    cost_factor           % サブリストのコスト係数 [nsublist×1]
    cost_constant         % サブリストのコスト定数 [nsublist×1]
    design_stress_factor  % サブリストの設計応力係数 [nsublist×1]
    idphase               % サブリストのフェーズ番号 [nsublist×1]
    type_name             % サブリストのタイプ絞込み条件 {nsublist×1}
  end

  properties(Dependent)
    nlist       % 断面リスト数
    nsublist    % サブリスト数（断面リストブロックのデータ行数）
    nsecOfList  % 断面リストごとの候補断面数 [nlist×1]
  end

  methods
    %----------------------------------------------------------------------
    function nlist = get.nlist(obj)
      nlist = length(obj.list);
    end
    %----------------------------------------------------------------------
    function nsublist = get.nsublist(obj)
      nsublist = length(obj.idphase);
    end
    %----------------------------------------------------------------------
    function nsecOfList = get.nsecOfList(obj)
      nsecOfList = zeros(obj.nlist,1);
      for i=1:obj.nlist
        nsecOfList(i) = size(obj.list{i},1);
      end
    end
    %----------------------------------------------------------------------
    function obj = SectionListHandler(listdir)
      obj.listdir = listdir;
    end
    %----------------------------------------------------------------------
    function [obj, products] = registerList(obj, section_list_name, ...
        section_type, section_type_name, idlist, file_name, ...
        idmaterial, cost_factor, cost_constant, design_stress_factor, ...
        isSN, idphase, type_name, material_names)
      %registerList - 断面リストの候補と照合用の製品表を読み込む
      %
      %   [obj, products] = registerList(obj, ...) は、
      %   公称断面積表にある耐震製品だけを候補に登録し、
      %   製品記号の末尾の番号が未対応の製品は警告して候補から除く。
      %   入力引数:
      %     obj               - 断面リストの管理オブジェクト
      %     section_list_name - 断面リスト名 {nlist×1}（一意）
      %     section_type      - 断面種別 [nlist×1]
      %     section_type_name - 鉄骨形状名 {nlist×1}
      %     idlist            - サブリストが属する断面リスト [nsublist×1]
      %     file_name         - サブリストのリストファイル名 {nsublist×1}
      %     idmaterial, cost_factor, cost_constant, design_stress_factor,
      %     isSN, idphase, type_name
      %                       - サブリストごとの入力値 [nsublist×1]
      %     material_names - モデルに登録した材料名（省略時は全製品）
      %
      %   出力引数:
      %     obj      - 選定条件を反映した断面リスト
      %     products - 仮定断面の照合に使う選定対象外の製品表

      % 断面リスト単位とサブリスト単位の入力値
      obj.name = section_list_name;
      obj.section_type_name = section_type_name;
      obj.section_type = section_type;
      obj.idmaterial = idmaterial;
      obj.cost_factor = cost_factor;
      obj.cost_constant = cost_constant;
      obj.design_stress_factor = design_stress_factor;
      obj.isSN = isSN;
      obj.idphase = idphase;
      obj.type_name = type_name;

      % 候補断面表の作成
      nlist_ = length(section_list_name);
      products = cell(nlist_, 1);
      obj.list = cell(nlist_,1);
      obj.dimension_array = cell(nlist_,1);
      obj.dimension_value_array = cell(nlist_,1);
      obj.idsublist = cell(nlist_,1);
      for i=1:nlist_
        % 同じ断面リスト名のサブリストを入力順に連結する
        idsubs = find(idlist(:)==i);
        list_subs = cell(numel(idsubs),1);
        nsubs = zeros(numel(idsubs),1);
        other = cell(numel(idsubs), 1);
        for k = 1:numel(idsubs)
          idsub = idsubs(k);
          file_ = fullfile(obj.listdir, file_name{idsub});
          opts = detectImportOptions(file_);
          opts.Delimiter = {','};
          opts.CommentStyle = '%';
          opts.VariableNamingRule ='preserve';
          list_sub = readtable(file_, opts);
          nsub = size(list_sub,1);
          isok = true(nsub,1);
          label_ = list_sub.label;
          type_ = list_sub.type;
          type_name_ = type_name{idsub};
          if iscell(label_)
            for j=1:nsub
              if ~isempty(label_{j})
                if label_{j}(1) == '%'
                  isok(j) = false;
                end
              end
              if ~isempty(type_name_)
                if ~strcmp(type_{j}, type_name_)
                  isok(j) = false;
                end
              end
            end
          else
            list_sub.label = cellstr(num2str(label_));
          end
          if obj.section_type(i) == PRM.BRB
            [list_sub.Anominal, numbers] = ...
              get_ubb_nominal_area(list_sub.symbol);
            if nargin >= 14
              % 解析材料が定義された芯材を探索対象にする。
              isok = isok & ismember(list_sub.material, material_names);
            end
            % タイプと材料の条件に合う製品だけを警告の対象にする。
            numbers = numbers(isok & ~cellfun(@isempty, numbers));
            if ~isempty(numbers)
              throw_warn('List', 'BrbProductIgnored', ...
                section_list_name{i}, numel(numbers), ...
                strjoin(unique(numbers), '、'), type_name_, ...
                file_name{idsub});
            end
            % 公称断面積表にある耐震製品だけを断面リストに登録する。
            isok = isok & ~isnan(list_sub.Anominal);
            % 元の表のうち、候補にない製品は入力の照合時だけ使う。
            if nargout > 1
              rows = ~isok & ~startsWith(list_sub.label, '%');
              other{k} = list_sub(rows, :);
              other{k}.idsublist = repmat(idsub, nnz(rows), 1);
            end
          end
          list_sub = list_sub(isok,:);
          if isempty(list_sub)
            throw_warn('List', 'EmptyAfterFilter', ...
              section_list_name{i}, type_name_, file_name{idsub});
          end
          % 個別処理（候補が0行でも列構成を揃える）
          switch obj.section_type(i)
            case PRM.WFS
              % H形鋼の場合
              % 呼称せいは、実せいを200 mm未満は25 mm単位、200 mm以上は
              % 50 mm単位で四捨五入した値とする。
              is_small_H = list_sub.H<200;
              Hnominal = list_sub.H;
              Hnominal(is_small_H) = round(list_sub.H(is_small_H)/25)*25;
              Hnominal(~is_small_H) = round(list_sub.H(~is_small_H)/50)*50;
              list_sub.Hnominal = Hnominal;
              list_sub.Bnominal = round(list_sub.B/25)*25;
            case PRM.BRB
              list_sub.dimension = get_brb_dimension(list_sub.symbol);
            case PRM.HSR
              % HSR（円形鋼管）の場合
              % CSVの列構成: label, type, symbol, D, t
              % dimensionとして[D, t]を格納
              n = size(list_sub,1);
              dimension_ = zeros(n,2);
              dimension_(:,1) = list_sub.D;     % 外径
              dimension_(:,2) = list_sub.t;     % 板厚
              list_sub.dimension = dimension_;
            case PRM.TB
              % 引張ブレースの場合
              % dimension: [shape_code, A(mm2), Ae(mm2)]
              n = size(list_sub, 1);
              dimension_ = zeros(n, 3);
              for j = 1:n
                dimension_(j, 1) = ...
                  PRM.get_tb_shape_code(list_sub.label{j});
              end
              dimension_(:, 2) = list_sub.A * 100; % cm2→mm2
              dimension_(:, 3) = list_sub.Ae * 100; % cm2→mm2
              list_sub.dimension = dimension_;
          end
          list_subs{k} = list_sub;
          nsubs(k) = size(list_sub,1);
        end
        if nargout > 1 && obj.section_type(i) == PRM.BRB
          products{i} = vertcat(other{:});
        end
        obj.list{i} = vertcat(list_subs{:});
        % repelemはスカラー入力で行を返すため列ベクトルにそろえる
        obj.idsublist{i} = reshape(repelem(idsubs, nsubs), [], 1);
        if isempty(obj.list{i})
          obj.dimension_array{i} = [];
        else
          % 寸法列はリストファイルの見出し名で読む（H形鋼はH・B・tw・
          % tf・r、角形鋼管はD・t・r、円形鋼管はD・t）
          switch obj.section_type(i)
            case {PRM.WFS, PRM.BWFS}
              obj.dimension_array{i} = table2array(obj.list{i}(:, ...
                {'H', 'B', 'tw', 'tf', 'r', 'Hnominal', 'Bnominal'}));
            case {PRM.HSS, PRM.BHSS}
              obj.dimension_array{i} = table2array( ...
                obj.list{i}(:, {'D', 't', 'r'}));
            case {PRM.BRB, PRM.HSR, PRM.BHSR, PRM.TB}
              obj.dimension_array{i} = obj.list{i}.dimension;
            otherwise
              obj.dimension_array{i} = [];
          end
        end
        obj.dimension_value_array{i} = obj.createDimensionValueArray(i);
      end
      return
    end
    %----------------------------------------------------------------------
    function addBrbProducts(obj, idList, product)
      %addBrbProducts - CHECKで指定製品を検定するための行を加える
      %
      %   addBrbProducts(obj, idList, product) は、元の製品表の行を
      %   検定用に加える。選定候補の寸法値の集合は変えない。
      %
      %   入力引数:
      %     obj     - 断面リストの管理オブジェクト
      %     idList  - 断面リスト番号
      %     product - 検定に使う製品行とサブリスト番号
      %
      %   出力引数:
      %     なし

      obj.idsublist{idList} = [obj.idsublist{idList}; product.idsublist];
      product.idsublist = [];
      product.dimension = get_brb_dimension(product.symbol);
      obj.list{idList} = [obj.list{idList}; product];

      return
    end
    %----------------------------------------------------------------------
    function values = createDimensionValueArray(obj, idList)
      %createDimensionValueArray - フェーズ別に候補寸法の集合を作る
      %
      %   values = createDimensionValueArray(obj, idList) は、所属する
      %   サブリストのフェーズ番号に従って選定候補の寸法を集める。
      %
      %   入力引数:
      %     obj - 断面リストの管理オブジェクト
      %     idList - 断面リスト番号
      %
      %   出力引数:
      %     values - フェーズ番号と寸法列ごとの候補値

      secdim = obj.dimension_array{idList};
      ids = obj.idsublist{idList}(1:size(secdim, 1));
      idphase_ = obj.idphase(ids);
      phase = unique(idphase_);
      values.phase = phase;
      values.column = cell(numel(phase), size(secdim, 2));
      for i = 1:numel(phase)
        is_phase = idphase_ <= phase(i);
        for j = 1:size(secdim, 2)
          values.column{i, j} = unique(secdim(is_phase, j))';
        end
      end

      return
    end
    %----------------------------------------------------------------------
    function values = getDimensionValues(obj, idList, idColumn, idPhase)
      cache = obj.dimension_value_array{idList};
      if nargin == 3
        idPhase = inf;
      end
      id = find(cache.phase <= idPhase, 1, 'last');
      if isempty(id)
        values = [];
      else
        values = cache.column{id, idColumn};
      end
      return
    end
    %----------------------------------------------------------------------
    function n = getMaxIdPhase(obj)
      %getMaxIdPhase - 全サブリストのフェーズ番号の最大値を返す
      n = max([0; obj.idphase(:)]);
      return
    end
    %----------------------------------------------------------------------
    function [dimension, idsection] = getDimension(obj, idList, idPhase)
      %getDimension - フェーズ内の候補断面の寸法配列を返す
      %
      %   [dimension, idsection] = getDimension(obj, idList, idPhase)
      %   は、指定フェーズまでの候補断面だけを返す。
      %
      %   入力引数:
      %     obj     - 断面リストの管理オブジェクト
      %     idList  - 断面リスト番号
      %     idPhase - 対象フェーズ
      %
      %   出力引数:
      %     dimension - 寸法配列
      %     idsection - 寸法配列に対応する断面表の行番号

      dimension = [];
      idsection = zeros(0,1);
      if isempty(obj.dimension_array{idList})
        return
      end
      % 検定用に末尾へ加えた製品は、候補の寸法配列には含まれない。
      dimension = obj.dimension_array{idList};
      ids = obj.idsublist{idList}(1:size(dimension, 1));
      is_phase = obj.idphase(ids) <= idPhase;
      dimension = dimension(is_phase, :);
      idsection = find(is_phase);

      return
    end
  end
end

function dimension = get_brb_dimension(symbol)
%get_brb_dimension - 製品記号から座屈拘束ブレースの寸法列を作る
%
%   dimension = get_brb_dimension(symbol) は、選定用と検定用の
%   製品を同じ列構成にする。
%
%   入力引数:
%     symbol - 製品記号のセル配列
%
%   出力引数:
%     dimension - 製品種別ID、系列番号、サブ番号、末尾の番号

dimension = zeros(numel(symbol), 4);
for j = 1:numel(symbol)
  sss = textscan(symbol{j}, '%s %f %f %f', 'Delimiter', {'-','(',')'});
  type = PRM.get_id_ubb_type(sss{1});
  dimension(j, :) = [type sss{2} sss{3} sss{4}];
end

return
end

function [area, numbers] = get_ubb_nominal_area(symbol)
%get_ubb_nominal_area - 耐震製品の記号から公称断面積を求める
%
%   [area, numbers] = get_ubb_nominal_area(symbol) は、製品記号の末尾と
%   サブ番号を照合し、該当する系列の公称断面積と、未対応の末尾の番号を
%   返す。
%
%   入力引数:
%     symbol - SS7製品記号のセル配列 [n×1]
%
%   出力引数:
%     area    - 公称断面積 [n×1] (cm²)。対象外の製品記号はNaN。
%     numbers - 未対応の末尾の番号 {n×1}。対応済みか対象外の製品記号は空。

% 列は製品種別、系列番号、公称断面積(cm²)、(012508)と(012509)の
% サブ番号の上限。上限0はその版に製品がないことを示す。
% UB440の200～400は、(012509)の製品リストにあるサブ番号1の芯材断面積を
% 四捨五入した推定値で、メーカーの公表値は未確認。ほかの65系列は
% 日鉄『アンボンドブレース』2025年9月版、耐震タイプNo.1～65。
list = [400 54 23 3 3; 400 72 31 3 3; 400 90 38 3 3; 400 108 46 3 3; ...
  400 126 54 3 3; 400 144 61 3 3; 400 162 69 3 3; 400 180 77 3 3; ...
  400 216 92 3 3; 400 253 108 3 3; 400 289 123 3 3; 400 325 138 3 3; ...
  400 361 154 3 3; 400 397 169 3 3; 400 433 184 3 3; 400 470 200 3 3; ...
  490 75 23 3 3; 490 100 31 3 3; 490 125 39 3 3; 490 150 46 3 3; ...
  490 175 54 3 3; 490 200 62 3 3; 490 225 70 3 3; 490 250 77 3 3; ...
  490 300 92 3 3; 490 350 108 3 3; 490 400 123 3 3; 490 450 139 3 3; ...
  490 500 154 3 3; 490 550 170 3 3; 490 600 184 3 3; 490 650 200 3 3; ...
  490 700 216 3 3; 490 750 231 3 3; 490 800 246 2 2; 490 850 262 3 3; ...
  490 900 278 3 3; ...
  385 200 52 3 3; 385 225 59 3 3; 385 250 65 3 3; 385 300 78 3 3; ...
  385 350 91 3 3; 385 400 104 3 3; 385 450 117 3 3; 385 500 130 3 3; ...
  385 550 143 3 3; 385 600 156 3 3; 385 650 169 3 3; 385 700 182 3 3; ...
  385 750 195 3 3; 385 800 208 3 3; 385 850 221 3 2; 385 900 234 3 3; ...
  385 950 247 2 2; ...
  440 200 46 0 3; 440 250 57 0 3; 440 300 68 0 3; 440 350 80 0 3; ...
  440 400 91 0 3; 440 450 103 3 3; 440 500 114 3 3; 440 550 125 3 3; ...
  440 600 137 3 3; 440 650 148 3 3; 440 700 160 3 3; 440 750 171 3 3; ...
  440 800 182 3 2; 440 850 193 3 2; 440 900 205 3 3; 440 950 216 3 3];
series = compose('UB%d-%03d', list(:, 1), list(:, 2));
area = nan(size(symbol));
% 製品記号の末尾の番号ごとに、製品があるサブ番号だけを照合する。
ids = {'012508', '012509'};
for i = 1:numel(ids)
  for subtype = 1:max(list(:, 3 + i))
    rows = list(:, 3 + i) >= subtype;
    names = strcat(series(rows), sprintf('-%d(%s)', subtype, ids{i}));
    [found, id] = ismember(symbol, names);
    values = list(rows, 3);
    area(found) = values(id(found));
  end
end
% 表にある製品種別のうち、ids にない末尾の番号だけを残す。
numbers = regexp(symbol, '(?<=\()\d+(?=\)$)', 'match', 'once');
types = compose('UB%d-', unique(list(:, 1)));
numbers(~startsWith(symbol, types) | ismember(numbers, ids)) = {''};

return
end
