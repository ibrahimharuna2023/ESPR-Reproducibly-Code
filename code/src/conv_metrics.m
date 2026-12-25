function c = conv_metrics(hist, cfg)
%CONV_METRICS  Convergence indicators of one run (Section 3.10.4).
%   Under the feasibility rules the best fitness J is not monotone: it can
%   rise when an infeasible best is replaced by a feasible one. Both
%   indicators therefore use the best solution's (feasibility, J) status:
%   t_last     : last iteration at which the swarm-best solution changed
%                (in J or in CV). After it, the search found nothing better.
%   t_within1  : first iteration from which the swarm best has the same
%                feasibility status as the final best and stays within 1 %
%                of the final J for the rest of the run.
%   t_feasible : first iteration at which the swarm best is feasible
%                (NaN if never).
J = hist.J(:); T = numel(J);
if isfield(hist, 'CV'), CV = hist.CV(:); else, CV = zeros(T,1); end
tol = cfg.constraint.cv_tol;
chg = find(abs(diff(J)) > 0 | abs(diff(CV)) > 0);
if isempty(chg), c.t_last = 1; else, c.t_last = chg(end) + 1; end
feasF = CV(end) <= tol; Jf = J(end);
ok = ((CV <= tol) == feasF) & (abs(J - Jf) <= 0.01 * max(abs(Jf), eps));
last_bad = find(~ok, 1, 'last');
if isempty(last_bad), c.t_within1 = 1; else, c.t_within1 = min(T, last_bad + 1); end
f = find(CV <= tol, 1);
if isempty(f), c.t_feasible = NaN; else, c.t_feasible = f; end
end
