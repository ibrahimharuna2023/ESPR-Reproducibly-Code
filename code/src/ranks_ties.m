function [r, tiecorr] = ranks_ties(x)
%RANKS_TIES  Average ranks with ties, and the tie correction sum(t^3 - t).
x = x(:); n = numel(x);
[xs, ord] = sort(x); r = zeros(n,1); tiecorr = 0; i = 1;
while i <= n
    j = i; while j < n && xs(j+1) == xs(i), j = j + 1; end
    r(ord(i:j)) = (i + j) / 2;
    t = j - i + 1; tiecorr = tiecorr + t^3 - t;
    i = j + 1;
end
end
