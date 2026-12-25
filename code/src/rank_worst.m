function idx = rank_worst(J, CV, cfg, n)
%RANK_WORST  Indices of the n worst solutions under the active
%   constraint-handling rule (used by the stall guard).
J = J(:); CV = CV(:);
if strcmp(cfg.constraint.mode, 'penalty')
    [~, o] = sort(J, 'descend');
else
    infeas = CV > cfg.constraint.cv_tol;
    CVk = CV; CVk(~infeas) = 0; CVk(~isfinite(CVk)) = realmax;
    [~, o] = sortrows([double(infeas) CVk J], [-1 -2 -3]);
end
idx = o(1:n);
end
