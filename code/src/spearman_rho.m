function rho = spearman_rho(x, y)
%SPEARMAN_RHO  Spearman rank correlation with average ranks for ties.
rx = ranks_ties(x); ry = ranks_ties(y);
rx = rx - mean(rx); ry = ry - mean(ry);
rho = sum(rx.*ry) / sqrt(sum(rx.^2) * sum(ry.^2));
end
