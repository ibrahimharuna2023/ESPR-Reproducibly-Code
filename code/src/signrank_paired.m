function r = signrank_paired(x, y, lower_is_better)
%SIGNRANK_PAIRED  Paired comparison of x and y (same seeds), two-sided
%   Wilcoxon signed-rank test with normal approximation, tie and continuity
%   correction (zero differences discarded), plus:
%   wins / ties / losses : runs in which x is better / equal / worse than y
%   r_rb  : matched-pairs rank-biserial correlation, (W_better - W_worse)/(W_better + W_worse),
%           from -1 (x always worse) to +1 (x always better)
%   med_diff : median of x - y
x = x(:); y = y(:); ok = isfinite(x) & isfinite(y); x = x(ok); y = y(ok);
d = x - y;
if ~lower_is_better, better = d > 0; worse = d < 0; else, better = d < 0; worse = d > 0; end
r.wins = sum(better); r.losses = sum(worse); r.ties = sum(d == 0);
r.med_diff = median(d); r.n_pairs = numel(d);
[r.p, ~, ~] = signrank_test(x, y);
dz = d(d ~= 0);
if isempty(dz), r.r_rb = 0; return; end
rk = ranks_ties(abs(dz));
if lower_is_better, Wb = sum(rk(dz < 0)); Ww = sum(rk(dz > 0));
else, Wb = sum(rk(dz > 0)); Ww = sum(rk(dz < 0)); end
r.r_rb = (Wb - Ww) / (Wb + Ww);
end
