function ev = eval_solution(cs, cfg, lvl, Qcand_kvar)
%EVAL_SOLUTION  Install capacitors, solve the power flow and compute the
%   normalised terms (Equations 3.6 to 3.8) and penalty (Equation 3.11).
%   Qcand_kvar: M x 1 ratings at the candidate buses (already in S).
net = cs.net; b = cs.base(lvl);
Q = zeros(net.nb,1); Q(cs.cand) = Qcand_kvar(:);
pf = bfs_powerflow(net, cfg.levels(lvl), Q, cfg);
ev.pf = pf; ev.converged = pf.converged;
ev.Qtot = sum(Qcand_kvar);
ev.F1 = pf.Ploss / b.Ploss0;
ev.F2 = sum((1 - pf.Vm).^2) / b.dVd0;
ev.F3 = ev.Qtot / cs.Q_budget;                 % = C_ann / C_B (see config)
% FIS inputs x1, x2 (Section 3.6.2): base-case or ideal-nadir scaling
ev.x1 = ev.F1; ev.x2 = ev.F2;
if strcmp(cfg.fis.input_scaling, 'utopia') && isfield(cs, 'utopia') && ~isempty(cs.utopia)
    u = cs.utopia(lvl);
    % an ideal value at or above the nadir (F = 1) leaves the scaling
    % undefined; that input then keeps base-case scaling (see utopia_probe)
    if isfinite(u.F1min) && u.F1min < 1, ev.x1 = (ev.F1 - u.F1min) / (1 - u.F1min); end
    if isfinite(u.F2min) && u.F2min < 1, ev.x2 = (ev.F2 - u.F2min) / (1 - u.F2min); end
end
if ischar(cfg.budget.fis_cost_ref), ev.x3 = ev.F3;
else, ev.x3 = ev.Qtot / (cfg.budget.fis_cost_ref * cs.Q_basis); end
vio_hi = max(0, pf.Vm - cfg.Vmax); vio_lo = max(0, cfg.Vmin - pf.Vm);
ev.Pi = cfg.lambda_v * sum(vio_hi.^2 + vio_lo.^2) + cfg.lambda_c * max(0, ev.F3 - 1)^2;
% NOTE: the budget penalty is written on the normalised cost (C_ann/C_B - 1),
% which equals (C_ann - C_B)/C_B. State this scaling in Section 3.5.6.
% Total normalised constraint violation for the feasibility rules:
% voltage violations as a fraction of the band width, budget as a fraction.
ev.Vviol = sum(vio_hi + vio_lo);                       % pu
ev.CV = ev.Vviol / (cfg.Vmax - cfg.Vmin) + max(0, ev.F3 - 1);
ev.feasible = ev.CV <= cfg.constraint.cv_tol;
end
