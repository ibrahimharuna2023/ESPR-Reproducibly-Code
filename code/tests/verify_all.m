function verify_all()
%VERIFY_ALL  Unit tests for the power flow, FIS and statistics code
%   (Section 3.6.7 and Tier 1 of Section 3.10.5). Run before any study.
here = fileparts(mfilename('fullpath')); addpath(fullfile(here, '..', 'src'));
cfg = config_fpso(); nfail = 0;
% ---- power flow: BFS against MATPOWER Newton-Raphson ----
for c = {'case33bw','case69'}
    cs = prepare_cases(c{1}, cfg);
    for l = 1:numel(cfg.levels)
        b = cs.base(l);
        nfail = nfail + check(b.nr_maxdV < 1e-6, sprintf('%s level %.2f: BFS vs NR max dV = %.2e pu', c{1}, cfg.levels(l), b.nr_maxdV));
        nfail = nfail + check(abs(b.pf.Ploss_kW - b.nr_Ploss_kW) < 0.01, sprintf('%s level %.2f: loss BFS %.4f vs NR %.4f kW', c{1}, cfg.levels(l), b.pf.Ploss_kW, b.nr_Ploss_kW));
    end
    % capacitor case
    Q = zeros(cs.net.nb,1); Q(cs.cand(1:2)) = [600; 300];
    pf = bfs_powerflow(cs.net, 1, Q, cfg); nr = nr_crosscheck(cs.net, 1, Q);
    nfail = nfail + check(max(abs(pf.Vm - nr.Vm)) < 1e-6, sprintf('%s with capacitors: BFS vs NR max dV = %.2e pu', c{1}, max(abs(pf.Vm - nr.Vm))));
end
% ---- FIS ----
fis = fis_init(cfg); th = repmat([0.25 0.5 0.75], 1, 3);
x = linspace(0,1,101);
mu = strong_partition(x, cfg.fis.peaks0);
nfail = nfail + check(max(abs(sum(mu,1) - 1)) < 1e-12, 'Strong partition: grades sum to one');
nfail = nfail + check(fis_eval(fis,[0 0 0],th) > fis_eval(fis,[1 1 1],th), 'FIS: best inputs score above worst inputs');
pq = arrayfun(@(a) fis_eval(fis,[a 0.5 0.5],th), x);
nfail = nfail + check(all(diff(pq) <= 1e-12), 'FIS: PQ non-increasing in loss');
pq = arrayfun(@(a) fis_eval(fis,[0.5 0.5 a],th), x);
nfail = nfail + check(all(diff(pq) <= 1e-12), 'FIS: PQ non-increasing in cost');
nfail = nfail + check(abs(fis_eval(fis,[0.5 0.5 0.5],th) - 0.5) < 1e-9, 'FIS: centre input gives PQ = 0.5 (Acceptable)');
rand('twister', 7); md = 0;
for k = 1:2000
    xx = rand(1,3) * 1.2; tt = mf_repair(rand(1,9), cfg.fis.delta);
    md = max(md, abs(fis_eval(fis, xx, tt) - fis_eval_full(fis, xx, tt)));
end
nfail = nfail + check(md < 1e-12, sprintf('Fast FIS (active rules) equals full 125-rule FIS: max diff %.1e', md));
R = fis.rules;
nfail = nfail + check(R(1,1,1) == 5 && R(5,5,5) == 1 && R(3,3,3) == 3 && R(3,3,1) == 5 && R(3,3,5) == 1, 'Rule table: corners and cost shifts');
t = mf_repair([0.9 0.1 0.12 0 0 0 1 1 1], 0.05); t = reshape(t,3,3);
ok = all(all(diff([zeros(1,3); t; ones(1,3)]) >= 0.05 - 1e-12));
nfail = nfail + check(ok, 'Membership repair: sorted with minimum gap 0.05');
% ---- statistics (reference values from the normal-approximation formulas) ----
p = ranksum_test(1:5, 6:10);  nfail = nfail + check(abs(p - 0.012186) < 1e-4, sprintf('Rank-sum p = %.6f (expected 0.012186)', p));
p = signrank_test(1:10, zeros(1,10)); nfail = nfail + check(abs(p - 0.005922) < 1e-5, sprintf('Signed-rank p = %.6f (expected 0.005922)', p));
pa = holm_adjust([0.01 0.04 0.03]); nfail = nfail + check(max(abs(pa(:)' - [0.03 0.06 0.06])) < 1e-12, 'Holm adjustment');
nfail = nfail + check(abs(spearman_rho(1:10, (1:10).^2) - 1) < 1e-12, 'Spearman: monotonic gives 1');
nfail = nfail + check(abs(vd_a12(1:5, 6:10, true) - 1) < 1e-12 && abs(vd_a12([1 1],[1 1],true) - 0.5) < 1e-12, 'Vargha-Delaney A12');
nfail = nfail + check(isequal(rank_weights(2), [9 4 1]/14), 'Rank exponent weights for z = 2');
% ---- network input: CSV round trip and registry ----
tmp = fullfile(tempdir, 'fpso_csv_test');
if exist(tmp, 'dir'), rmdir(tmp, 's'); end
mpc_to_csv('case33bw', tmp);
spec = struct('name','csv_test','kind','csv','source',tmp);
c1 = prepare_cases(spec, cfg); c0 = prepare_cases('case33bw', cfg);
d = abs(c1.base(2).pf.Ploss_kW - c0.base(2).pf.Ploss_kW);
nfail = nfail + check(d < 1e-6, sprintf('CSV round trip: loss %.4f vs %.4f kW', c1.base(2).pf.Ploss_kW, c0.base(2).pf.Ploss_kW));
c2 = cfg; c2.networks = {'case33bw', tmp};
sp = network_registry(c2);
nfail = nfail + check(numel(sp) == 2 && strcmp(sp(2).kind, 'csv'), 'Registry: MATPOWER name and CSV folder resolved');
fid = fopen(fullfile(tmp,'branch.csv'),'a'); fprintf(fid,'5,20,0.1,0.1,1\n'); fclose(fid);
try, prepare_cases(spec, cfg); bad = false; catch, bad = true; end
nfail = nfail + check(bad, 'Loader rejects a meshed (non-radial) network');
rmdir(tmp, 's');
% ---- feasibility rules (Deb, 2000) ----
nfail = nfail + check(is_better(0.9, 0, 0.1, 0.01, cfg), 'Feasible beats infeasible regardless of objective');
nfail = nfail + check(is_better(0.5, 0.01, 0.1, 0.02, cfg), 'Smaller violation wins between infeasible solutions');
nfail = nfail + check(is_better(0.1, 0, 0.2, 0, cfg), 'Lower objective wins between feasible solutions');
% ---- ideal-nadir scaling and calibration score ----
cs = prepare_cases('case33bw', cfg); cs.utopia = struct('F1min', {0.6 0.6 0.6}, 'F2min', {0.4 0.4 0.4}, 'Ploss_min_kW', NaN, 'Q_kvar', NaN);
ev = eval_solution(cs, cfg, 2, zeros(cs.M,1));
nfail = nfail + check(abs(ev.x1 - 1) < 1e-12 && abs(ev.x2 - 1) < 1e-12, 'Ideal-nadir scaling: base case maps to 1 (nadir)');
C.X = [0 0 0; 1 1 1]; C.pairs_train = [1 2]; C.pairs_test = [1 2];
[J1] = calib_score(C, fis, repmat([0.25 0.5 0.75],1,3), 'train');
nfail = nfail + check(J1 == 0, 'Calibration score: dominating plan ordered above dominated plan');
% ---- convergence indicators, paired test, ideal-point guard ----
h.J = [5 3 3 0.9 0.8 0.8 0.8]'; h.CV = [1 1 0.5 0 0 0 0]';
c = conv_metrics(h, cfg);
nfail = nfail + check(c.t_last == 5 && c.t_feasible == 4 && c.t_within1 == 5, sprintf('Convergence indicators: last change %d, within 1%% %d, first feasible %d', c.t_last, c.t_within1, c.t_feasible));
q = signrank_paired([1 2 3 4], [2 3 4 5], true);
nfail = nfail + check(q.wins == 4 && q.losses == 0 && abs(q.r_rb - 1) < 1e-12, 'Paired comparison: wins and rank-biserial');
cs2 = prepare_cases('case33bw', cfg);
cs2.utopia = struct('F1min', {0.6 1.3 NaN}, 'F2min', {0.4 0.4 0.4}, 'Ploss_min_kW', NaN, 'Q_kvar', NaN);
e2 = eval_solution(cs2, cfg, 2, zeros(cs2.M,1)); e3 = eval_solution(cs2, cfg, 3, zeros(cs2.M,1));
nfail = nfail + check(abs(e2.x1 - e2.F1) < 1e-12 && abs(e3.x1 - e3.F1) < 1e-12, 'Ideal at or above nadir, or undefined: base-case scaling kept');
fis2 = fis_init(cfg); s2 = stage2_switch(cs2, cfg, fis2, 1, [2000; 2000; zeros(cs2.M-2,1)], repmat([0.25 0.5 0.75],1,3));
nfail = nfail + check(any(strcmp(s2.stop_reason, {'target_reached','reversed_no_improvement','no_bank_can_rise','no_bank_can_fall'})), ['Stage 2 records a stop reason: ' s2.stop_reason]);
% ---- local refinement never worsens a plan ----
cs3 = prepare_cases('case33bw', cfg); fis3 = fis_init(cfg); q0 = zeros(cs3.M,1); q0(1:2) = [300; 300];
[J0, CV0] = fitness(cs3, cfg, fis3, 2, q0, [], 'UTOPIA_LOSS', 2);
[~, J1, CV1] = local_refine(cs3, cfg, fis3, 2, q0, 'UTOPIA_LOSS');
nfail = nfail + check(~is_better(J0, CV0, J1, CV1, cfg), sprintf('Local refinement does not worsen a plan under the feasibility rules (F1 %.4f, CV %.3f -> F1 %.4f, CV %.3f)', J0, CV0, J1, CV1));
fprintf('\n%d test(s) failed.\n', nfail);
if nfail > 0, error('verify_all:failed', 'Verification failed.'); end
end
function f = check(cond, msg)
if cond, fprintf('PASS  %s\n', msg); f = 0; else, fprintf('FAIL  %s\n', msg); f = 1; end
end
