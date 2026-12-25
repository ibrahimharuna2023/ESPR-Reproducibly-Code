function pr = feasibility_probe(cs, cfg, fis)
%FEASIBILITY_PROBE  Can the voltage band be met at nominal load, and how
%   much compensation does it need? Two searches on the candidate buses:
%     1. 'within_budget'   : minimise total voltage violation, budget enforced
%     2. 'min_compensation': minimise installed kVAr subject to the voltage
%                            band (no budget). Gives Q_required and
%                            beta_required = Q_required / Q_basis.
%   If search 1 cannot reach zero violation, no method in the study can
%   meet the band within the budget, and this is reported as a property of
%   the network rather than a failure of an algorithm.
lvl = cfg.nominal_idx; %#ok<NASGU>
set_names = {'within_budget', 'min_compensation'};
methods   = {'PROBE', 'PROBE_Q'};
for k = 1:2
    best = [];
    for s = cfg.probe.seeds
        o = pso_optimise(cs, cfg, fis, methods{k}, s);
        if isempty(best) || is_better(o.Jbest, o.CVbest, best.Jbest, best.CVbest, cfg), best = o; end
    end
    pr(k).setting = set_names{k}; %#ok<AGROW>
    pr(k).Vmin = min(best.ev.pf.Vm);
    pr(k).Qtot_kvar = sum(best.Qcand);
    pr(k).budget_kvar = cs.Q_budget;
    pr(k).Q_basis_kvar = cs.Q_basis;
    if k == 1
        pr(k).min_violation_pu = best.Jbest;
        pr(k).reachable = best.Jbest <= 0 && best.CVbest <= cfg.constraint.cv_tol;
        pr(k).beta_required = NaN;
    else
        pr(k).min_violation_pu = best.CVbest * (cfg.Vmax - cfg.Vmin);
        pr(k).reachable = best.CVbest <= 0;
        pr(k).beta_required = pr(k).Qtot_kvar / cs.Q_basis;
    end
    fprintf('  probe %-17s Vmin %.4f pu, violation %.4g pu, Q %d kVAr, reachable %d\n', ...
        set_names{k}, pr(k).Vmin, pr(k).min_violation_pu, pr(k).Qtot_kvar, pr(k).reachable);
end
fprintf('  budget %.0f kVAr = %.3f x basis. Probe estimate of required ratio: %.3f\n', ...
    cs.Q_budget, cs.Q_budget / cs.Q_basis, pr(2).beta_required);
if ~pr(1).reachable
    warning('feasibility_probe:unreachable', ['%s: the voltage band %.2f-%.2f pu was not reached within the budget. ' ...
        'The probe estimates a budget ratio of %.3f is needed.'], cs.net.name, cfg.Vmin, cfg.Vmax, pr(2).beta_required);
end
end
