function [idnode2df, idnode2ind, idstory2noderep, xr, yr, ndf, ...
  idf2node, story_isrigid] = countup_node2df(com)
%countup_node2df - 節点と自由度番号の対応を求める
%
%   [idnode2df, idnode2ind, idstory2noderep, xr, yr, ndf, ...
%     idf2node, story_isrigid] = countup_node2df(com) は、剛床の
%   共有自由度と節点の同一化を反映する。
%
%   入力引数:
%     com - 節点と層の情報
%
%   出力引数:
%     idnode2df - 節点の6成分に対応する自由度番号
%     idnode2ind - 剛床の代表節点番号。独立節点は自分自身
%     idstory2noderep - 層ごとの剛床の代表節点番号
%     xr, yr - 剛床重心からの距離 [mm]
%     ndf - 未使用番号を含む自由度数
%     idf2node - 自由度ごとの節点番号と成分。未使用番号は0
%     story_isrigid - 各層の剛床仮定の有無

% 共通定数
nnode = com.nnode;
nstory = com.nstory;

% 共通配列
node = com.node;
story = com.story;
story_isrigid = story.isrigid;

% 剛床の代表節点
idnode2ind = (1:nnode)';
idstory2noderep = nan(nstory,1);
for is=1:nstory
  if story_isrigid(is)
    ttt = find(node.idz==story.idz(is)&node.type==PRM.NODE_STANDARD);
    if isempty(ttt)
      % 剛床に属する節点がない
      story_isrigid(is) = false;
      continue
    end
    idnode2ind(ttt) = ttt(1);
    idstory2noderep(is) = ttt(1);
  end
end

% 節点の独立自由度数
jf = 3*ones(nnode,1);
jf(unique(idnode2ind)) = 6;

% 剛床の節点自由度変換
idnode2df = zeros(nnode,6);
njef = cumsum(jf);
njsf = [1; njef(1:end-1)+1];
ndf = njef(end);
for i = 1:nnode
  if jf(i) == 6
    idnode2df(i,:) = njsf(i):njef(i);
  else
    idnode2df(i,1) = idnode2df(idnode2ind(i),1);
    idnode2df(i,2) = idnode2df(idnode2ind(i),2);
    idnode2df(i,3:5) = njsf(i):njef(i);
    idnode2df(i,6) = idnode2df(idnode2ind(i),6);
  end
end

% 同一化節点の自由度番号付け替え
for i=1:nnode
  if node.idrep(i)==0
    continue
  end
  idnoderep = node.idrep(i);
  idnode2df(i,:) = idnode2df(idnoderep,:);
end

% 重心からの節点距離
xr = zeros(nnode,1);
yr = zeros(nnode,1);
for i = 1:nnode
  if node.type(i) ~= PRM.NODE_STANDARD
    continue
  end
  % 代表節点の層番号
  ist = find(story.idz == node.idstory(idnode2ind(i)));
  % 重心が指定されているか判定
  if isempty(ist)
    continue
  end
  if story.isrigid(ist) && ~isnan(story.xg(ist))
    % 重心からの距離の計算
    xr(i) = node.x(i) - story.xg(ist);
    yr(i) = node.y(i) - story.yg(ist);
  end
end

% 移動元の番号は対応表に残さない。剛床で共有する3成分は
% 同じ自由度を持つ節点の番号順にかかわらず剛床の代表節点を使う。
idf2node = zeros(ndf,2);
for in = find(node.idrep == 0)'
  idf = idnode2df(in,:);
  idf2node(idf,1) = in;
  idf2node(idf,2) = (1:6)';
  idf2node(idf([1 2 6]),1) = idnode2ind(in);
end

return
end
