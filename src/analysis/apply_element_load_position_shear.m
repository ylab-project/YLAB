function dfn = apply_element_load_position_shear(dfn, position_q, ...
  nominal_girder, idmg2m, lm, lf, selected, end_member, face)
%apply_element_load_position_shear - 断面算定位置のせん断力を採用する
%
%   dfn = apply_element_load_position_shear(dfn, position_q,
%   nominal_girder, idmg2m, lm, lf, selected, end_member, face) は、
%   梁端と1/4・3/4位置のQから計算編6.3.8の断面算定位置の値を採る。
%
%   入力引数:
%     dfn             - 基本荷重または組合せ後の名目部材設計応力
%     position_q      - 同じ荷重ケースの名目梁1/4・3/4位置Q
%     nominal_girder  - 名目梁情報
%     idmg2m          - 梁番号から部材番号への対応
%     lm              - 要素長
%     lf              - フェイス長構造体
%     selected        - 比較する名目部材の行マスク（省略時は全梁）
%     end_member, face - 位置応力の計算で求めた両外端の部材番号と
%                        フェイス長 [nng×2]。省略時は配置から求める。
%
%   出力引数:
%     dfn - 位置Qを反映した名目部材設計応力
if nargin < 7
  selected = true(size(dfn, 1), 1);
end
if ~any(~isnan(position_q(selected, :, :)), 'all')
  return
end

if nargin < 8
  [end_member, face] = get_nominal_girder_end_members( ...
    nominal_girder.idmeg, idmg2m, lf);
end
for ing = reshape(find(selected(nominal_girder.idnominal)), 1, [])
  inm = nominal_girder.idnominal(ing);
  if all(isnan(position_q(inm, :, :)), 'all')
    continue
  end
  if all(end_member(ing, :) == 0)
    continue
  end

  for iside = 1:2
    im = end_member(ing, iside);
    force_column = 3 + 6 * (iside - 1);
    if face(ing, iside) <= lm(im) / 4
      for ilc = 1:size(dfn, 3)
        quarter_q = position_q(inm, iside, ilc);
        if isnan(quarter_q)
          continue
        end
        end_q = dfn(inm, force_column, ilc);
        dfn(inm, force_column, ilc) = absmax(end_q, quarter_q);
      end
    else
      for ilc = 1:size(dfn, 3)
        quarter_q = position_q(inm, iside, ilc);
        if isnan(quarter_q)
          continue
        end
        dfn(inm, force_column, ilc) = quarter_q;
      end
    end
  end
end

return
end
