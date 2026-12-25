function A = vd_a12(x, y, lower_is_better)
%VD_A12  Vargha-Delaney effect size: probability that a value drawn from x
%   is better than a value drawn from y, with ties counted as one half.
x = x(:); y = y(:).';
X = repmat(x, 1, numel(y)); Y = repmat(y, numel(x), 1);
if lower_is_better, g = X < Y; else, g = X > Y; end
A = (sum(g(:)) + 0.5*sum(X(:) == Y(:))) / numel(X);
end
