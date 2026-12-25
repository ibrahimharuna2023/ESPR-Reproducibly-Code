function mu = strong_partition(x, p)
%STRONG_PARTITION  Membership grades of five triangular functions forming
%   a strong fuzzy partition with peaks p(1) < ... < p(5) (Equation 3.15).
%   Returns a 5 x numel(x) matrix whose columns sum to one.
x = x(:).'; n = numel(x); mu = zeros(5, n);
xc = min(max(x, p(1)), p(5));
for j = 1:4
    in = xc >= p(j) & xc <= p(j+1);
    s = (xc(in) - p(j)) / (p(j+1) - p(j));
    mu(j, in)   = max(mu(j, in), 1 - s);
    mu(j+1, in) = max(mu(j+1, in), s);
end
end
