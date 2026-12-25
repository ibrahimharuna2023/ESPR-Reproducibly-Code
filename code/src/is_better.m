function b = is_better(J1, CV1, J2, CV2, cfg)
%IS_BETTER  True if solution 1 is better than solution 2.
%   'feasibility' mode applies Deb's rules (Deb, 2000):
%     both feasible -> lower J wins; feasible beats infeasible;
%     both infeasible -> lower total violation CV wins.
%   'penalty' mode compares J only (J already includes the penalty).
if strcmp(cfg.constraint.mode, 'penalty')
    b = J1 < J2; return;
end
tol = cfg.constraint.cv_tol;
f1 = CV1 <= tol; f2 = CV2 <= tol;
if f1 && f2,      b = J1 < J2;
elseif f1,        b = true;
elseif f2,        b = false;
else,             b = CV1 < CV2;
end
end
