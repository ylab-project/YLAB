function throw_msg_impl(severity, cat, id, varargin)
%throw_msg_impl - エラー/警告の共通処理（内部関数）
%
%   throw_msg_impl(severity, cat, id, varargin) は、指定したファイルに
%   記録してからエラーまたは警告を通知する。分類とIDが空の場合は
%   記録先を指定する。空のファイル名で前回の指定を解除する。
%
%   入力引数:
%     severity - エラーまたは警告の区分
%     cat, id - メッセージの分類と識別子
%     varargin - 文面に埋め込む値、または記録先のファイル名
%
%   出力引数:
%     なし

persistent errfile
persistent msgtable

% 初期化処理: catとidが空、かつvararginが文字列の場合
if isempty(cat) && isempty(id) && ~isempty(varargin) && ischar(varargin{1})
  errfile = varargin{1};
  if isempty(errfile)
    return
  end
  fid = fopen(errfile, 'w');
  if fid ~= -1
    fclose(fid);
  end
  return;
end

% メッセージ表は初回使用時に読み込む
if isempty(msgtable)
  msgtable = error_messages_table();
end
msg = get_message(id, msgtable, varargin);
fullID = sprintf('YLAB:%s:%s', cat, id);

% ファイル出力（登録されている場合）
if ~isempty(errfile)
  write_to_file(errfile, severity, fullID, msg);
  % 旧カテゴリの互換出力
  legacyCat = legacy_category_map(id);
  if ~isempty(legacyCat)
    legacyID = sprintf('YLAB:%s:%s', legacyCat, id);
    write_to_file(errfile, 'deprecated', legacyID, msg);
  end
end

% severityに応じてエラーまたは警告を発行
switch severity
  case 'error'
    % msg は整形済みなので書式文字列として解釈させない（'%' を含み得る）
    throwAsCaller(MException(fullID, '%s', msg));
  case 'warning'
    % この警告だけ呼び出し履歴を省き、終了時に元の設定に戻す。
    warnState = warning('off', 'backtrace');
    restoreWarn = onCleanup(@() warning(warnState));
    warning(fullID, '%s', msg);
  otherwise
    error('throw_msg_impl:InvalidSeverity', ...
      'severity must be ''error'' or ''warning''');
end

return
end

function write_to_file(errfile, severity, fullID, msg)
%write_to_file - ファイルにメッセージを書き出す
%
%   write_to_file(errfile, severity, fullID, msg) は、通知を追記する。
%
%   入力引数:
%     errfile - 記録先のファイル名
%     severity, fullID - 通知区分と分類を含む識別子
%     msg - 記録する文面
%
%   出力引数:
%     なし

fid = fopen(errfile, 'a');
if fid ~= -1
  fprintf(fid, '[%s][%s] %s\n', upper(severity), fullID, msg);
  fclose(fid);
end

return
end

function legacyCat = legacy_category_map(id)
%legacy_category_map - 旧カテゴリを返す（互換出力用）
%
%   legacyCat = legacy_category_map(id) は、
%   エラーIDに対応する旧カテゴリ文字列を返す。
%   対応がない場合は空文字列を返す。
%
%   入力引数:
%     id - エラーID (char)
%
%   出力引数:
%     legacyCat - 旧カテゴリ文字列 (char)
map = {
  'SectionListNotFound', 'SectionList'; ...
  'EmptyAfterFilter',    'SectionList'; ...
  'limit_jbs_section',   'Parse'; ...
  'limit_slr_section',   'Parse'; ...
  'NoWfsCandidate',      'Search'; ...
  'NoHssCandidate',      'Search'; ...
  'NodeNotFound',        'read_frame_data'; ...
  'ParpoolFailed',       'Parallel'};
idx = find(strcmp(map(:,1), id), 1);
if isempty(idx)
  legacyCat = '';
else
  legacyCat = map{idx, 2};
end

return
end

function msg = get_message(id, msgtable, argin)
%get_message - メッセージテーブルからメッセージを取得
%
%   msg = get_message(id, msgtable, argin) は、識別子に対応する
%   文面に指定された引数を埋め込む。
%
%   入力引数:
%     id - メッセージの識別子
%     msgtable - メッセージの定義表
%     argin - 文面に埋め込む引数のセル配列
%
%   出力引数:
%     msg - 表示する文面

% 指定されたIDに対応するメッセージを検索
idx = find(strcmp(msgtable.id, id), 1);
if isempty(idx)
  idx = find(strcmp(msgtable.id, 'UnknownError'), 1);
end

% メッセージ検索
msgfmt = msgtable.message{idx};

% 可変サフィックス ([[...]]) の処理
has_arg = ~isempty(argin);
opt_pattern = '\[\[(.*?)\]\]';
if has_arg
  msgfmt = regexprep(msgfmt, opt_pattern, '（$1）');
else
  msgfmt = regexprep(msgfmt, opt_pattern, '');
end

% 数値/論理引数は文字列に変換
if has_arg
  for i = 1:numel(argin)
    if isnumeric(argin{i}) || islogical(argin{i})
      argin{i} = strtrim(num2str(argin{i}(:).'));
    end
  end
end

% フォーマット指定子が含まれている場合のみ sprintf
if has_arg && contains(msgfmt, '%')
  msg = sprintf(msgfmt, argin{:});
else
  msg = msgfmt;
end

return
end
