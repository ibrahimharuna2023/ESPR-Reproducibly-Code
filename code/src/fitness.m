function [J, CV, ev, PQ] = fitness(cs, cfg, fis, lvl, Qcand, th, method, z)
%FITNESS  Objective J and total constraint violation CV of a solution.
%   'FPSO'  : J = 1 - PQ                       (Equation 3.13)
%   'PSO'   : J = F, the weighted sum          (Equations 3.9, 3.12)
%   'PROBE' : J = total voltage violation (pu), used by feasibility_probe
%   In 'penalty' mode the legacy penalty is added to J (CV still reported).
%   Non-converged power flow: J = J_fail and CV = Inf.
if strcmp(method, 'CALIB')                 % membership calibration, no power flow
    [J, ev] = calib_score(cs.calib, fis, th, 'train'); CV = 0; PQ = NaN; return;
end
ev = eval_solution(cs, cfg, lvl, Qcand);
PQ = NaN;
if ~ev.converged, J = cfg.pf.J_fail; CV = Inf; return; end
switch method
    case 'FPSO'
        PQ = fis_eval(fis, [ev.x1 ev.x2 ev.x3], th);
        J = 1 - PQ;
    case 'PROBE'
        J = ev.Vviol;
    case 'PROBE_Q'
        J = ev.Qtot / 1000;                 % MVAr installed, minimised
    case 'UTOPIA_LOSS'
        J = ev.F1;                          % loss term alone (ideal point)
    case 'UTOPIA_VDEV'
        J = ev.F2;                          % voltage term alone (ideal point)
    otherwise
        w = rank_weights(z);
        J = w(1)*ev.F1 + w(2)*ev.F2 + w(3)*ev.F3;
end
CV = ev.CV;
if strcmp(method, 'PROBE')
    CV = max(0, ev.F3 - 1);                 % only the budget is a constraint here
    if isfield(cs, 'probe_no_budget') && cs.probe_no_budget, CV = 0; end
elseif strcmp(method, 'PROBE_Q')
    CV = ev.Vviol / (cfg.Vmax - cfg.Vmin);  % only the voltage band is a constraint
elseif strncmp(method, 'UTOPIA', 6)
    CV = ev.CV;                             % ideal point over the feasible set (all constraints)
    if isfield(cs, 'utopia_budget_only') && cs.utopia_budget_only
        CV = max(0, ev.F3 - 1);             % fallback when the band is unreachable at this level
    end
end
if strcmp(cfg.constraint.mode, 'penalty') && ~strncmp(method, 'PROBE', 5) && ~strncmp(method, 'UTOPIA', 6)
    J = J + ev.Pi;
end
end
