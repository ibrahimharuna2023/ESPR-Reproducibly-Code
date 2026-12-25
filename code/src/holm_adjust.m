function padj = holm_adjust(p)
%HOLM_ADJUST  Holm step-down adjusted p-values.
p = p(:); m = numel(p); [ps, ord] = sort(p);
a = min(1, (m - (0:m-1)') .* ps);
a = cummax_local(a);
padj = zeros(m,1); padj(ord) = a;
end
function y = cummax_local(x)
y = x; for k = 2:numel(x), y(k) = max(y(k-1), x(k)); end
end
