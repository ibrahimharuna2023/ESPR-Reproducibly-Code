function m = perf_metrics(cs, cfg, lvl, Qcand, z)
%PERF_METRICS  Common performance metrics, Table 3.13, plus the common
%   score F (Equation 3.9) used to judge every method on one yardstick.
if nargin < 5, z = cfg.z_main; end
ev = eval_solution(cs, cfg, lvl, Qcand);
pf = ev.pf; b = cs.base(lvl);
m.Ploss_kW = pf.Ploss_kW;
m.LRI  = (b.Ploss0 - pf.Ploss) / b.Ploss0 * 100;
m.VDI  = sqrt(mean((1 - pf.Vm).^2));
m.Vmin = min(pf.Vm);
m.Vmax = max(pf.Vm);
S = abs(pf.Pslack + 1j*pf.Qslack);
m.PF   = pf.Pslack / S;
m.PF_leading = pf.Qslack < 0;
m.Sslack_kVA = S * cs.net.baseMVA * 1000;
m.Qtot_kvar = ev.Qtot;
m.F1 = ev.F1; m.F2 = ev.F2; m.F3 = ev.F3;
w = rank_weights(z);
m.Fscore = w(1)*ev.F1 + w(2)*ev.F2 + w(3)*ev.F3;
m.compliant = ev.feasible;
m.converged = ev.converged;
m.THD = thd_check(cs, cfg, Qcand);
if isfinite(cfg.econ.C_u)
    m.Cann = cfg.econ.C_u * ev.Qtot / cfg.T_life;          % Naira per year, Equation 3.8
else
    m.Cann = NaN;
end
end
