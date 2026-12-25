function [p, U, zstat] = ranksum_test(x, y)
%RANKSUM_TEST  Two-sided Wilcoxon rank-sum (Mann-Whitney U) test with
%   normal approximation, tie correction and continuity correction.
x = x(:); y = y(:); x = x(isfinite(x)); y = y(isfinite(y));
n1 = numel(x); n2 = numel(y); n = n1 + n2;
[r, tc] = ranks_ties([x; y]);
U = sum(r(1:n1)) - n1*(n1+1)/2;
mu = n1*n2/2;
sig = sqrt(n1*n2/12 * ((n+1) - tc/(n*(n-1))));
if sig == 0, p = 1; zstat = 0; return; end
zstat = (U - mu - 0.5*sign(U - mu)) / sig;
p = min(1, erfc(abs(zstat)/sqrt(2)));
end
