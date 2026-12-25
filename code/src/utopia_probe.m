function U = utopia_probe(cs, cfg, fis, levels, U)
%UTOPIA_PROBE  Ideal (utopia) point of the loss and voltage terms at each
%   loading level, for ideal-nadir scaling of the FIS inputs (Section 3.6.2).
%   For each level, F1 and F2 are each minimised alone on the candidate
%   buses by PSO with the feasibility rules:
%     1. over the feasible set (voltage band and budget). If the best plan
%        found is feasible, its value is the ideal point ('feasible').
%     2. If no feasible plan is found, the band is unreachable at that level,
%        and the ideal point is taken over the budget-feasible set instead
%        ('budget_only').
%     3. An ideal value must lie below the nadir (the base case, F = 1).
%        If it does not, the scaling is not defined and that input falls back
%        to base-case scaling at that level ('base_fallback').
%   A heuristic search gives an upper estimate of the true ideal value, so
%   a plan found later may score slightly below it; the FIS clips such
%   inputs to 0.
%   U = utopia_probe(cs, cfg, fis, levels, U) recomputes only the given
%   levels and keeps the other entries of an existing U.
L = numel(cfg.levels);
if nargin < 4 || isempty(levels), levels = 1:L; end
if nargin < 5 || isempty(U)
    U = struct('F1min', num2cell(NaN(1,L)), 'F2min', NaN, 'Ploss_min_kW', NaN, 'Q_kvar', NaN, ...
               'basis1', '', 'basis2', '', 'feasible_found', NaN);
end
names = {'UTOPIA_LOSS', 'UTOPIA_VDEV'};
for l = levels
    val = zeros(1,2); basis = cell(1,2); bestL = [];
    feas_any = false;
    for k = 1:2
        [b, feas] = search(cs, cfg, fis, l, names{k}, false);
        if feas
            basis{k} = 'feasible'; feas_any = true;
        else
            [b, ~] = search(cs, cfg, fis, l, names{k}, true);
            basis{k} = 'budget_only';
        end
        val(k) = b.Jbest;
        if val(k) >= 1 - 1e-9
            val(k) = NaN; basis{k} = 'base_fallback';
        end
        if k == 1, bestL = b; end
    end
    U(l).F1min = val(1); U(l).F2min = val(2);
    U(l).Ploss_min_kW = bestL.ev.pf.Ploss_kW; U(l).Q_kvar = sum(bestL.Qcand);
    U(l).basis1 = basis{1}; U(l).basis2 = basis{2}; U(l).feasible_found = feas_any;
    fprintf('  utopia level %.2f: F1min %.4f (%s), F2min %.4f (%s)\n', cfg.levels(l), U(l).F1min, basis{1}, U(l).F2min, basis{2});
end
end

function [best, feas] = search(cs, cfg, fis, l, name, budget_only)
c = cs; c.opt_level = l; c.utopia_budget_only = budget_only;
best = [];
for s = cfg.utopia.seeds
    o = pso_optimise(c, cfg, fis, name, s);
    if isfield(cfg.utopia, 'refine') && cfg.utopia.refine
        [Qr, Jr, CVr] = local_refine(c, cfg, fis, l, o.Qcand, name);
        if is_better(Jr, CVr, o.Jbest, o.CVbest, cfg)
            o.Qcand = Qr; o.Jbest = Jr; o.CVbest = CVr; o.ev = eval_solution(c, cfg, l, Qr);
        end
    end
    if isempty(best) || is_better(o.Jbest, o.CVbest, best.Jbest, best.CVbest, cfg), best = o; end
end
feas = best.CVbest <= cfg.constraint.cv_tol;
end
