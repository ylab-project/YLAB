function createConstraintValidator(secmgr, secList, ...
  standardAccessor, idMapper, columnBaseList, lb, ub)
% SectionConstraintValidatorインスタンスを作成・初期化
%
% この関数は、SectionConstraintValidatorのインスタンスを作成し、
% SectionManagerのconstraintValidatorプロパティに設定する。
% IdMapperとSectionStandardAccessorは事前に作成されている必要がある。
%
% Syntax
%   createConstraintValidator(secmgr, secList, standardAccessor, ...
%     idMapper, columnBaseList, lb, ub)
%
% Inputs
%   secmgr - SectionManager オブジェクト
%   secList - SectionListHandlerオブジェクト
%   standardAccessor - SectionStandardAccessorオブジェクト
%   idMapper - IdMapperオブジェクト
%   columnBaseList - 柱脚リスト
%   lb - 入力で指定した設計変数の下限値 [nxvar×1]（NaN=指定なし）
%   ub - 入力で指定した設計変数の上限値 [nxvar×1]（NaN=指定なし）
%
% Example
%   >> secmgr.createConstraintValidator(secList, standardAccessor, ...
%        idMapper, columnBaseList, lb, ub);

% isVarofSlistをIdMapperプロパティから取得
isVarofSlist = idMapper.isVarofSlist;

% SectionConstraintValidatorインスタンスを作成
secmgr.constraintValidator_ = SectionConstraintValidator(secList, ...
  standardAccessor, isVarofSlist, idMapper, columnBaseList, lb, ub);

return
end
