function [p, W, zstat] = signrank_test(x, y)
%SIGNRANK_TEST  Two-sided Wilcoxon signed-rank test for paired data,
%   normal approximation with tie and continuity correction. Zero
%   differences are discarded.
d = x(:) - y(:); d = d(isfinite(d) & d ~= 0); n = numel(d);
if n == 0, p = 1; W = 0; zstat = 0; return; end
[r, tc] = ranks_ties(abs(d));
W = sum(r(d > 0));
mu = n*(n+1)/4;
sig = sqrt(n*(n+1)*(2*n+1)/24 - tc/48);
if sig == 0, p = 1; zstat = 0; return; end
zstat = (W - mu - 0.5*sign(W - mu)) / sig;
p = min(1, erfc(abs(zstat)/sqrt(2)));
end
