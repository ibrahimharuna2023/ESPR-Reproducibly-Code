function summ = reproduce_table3()
%REPRODUCE_TABLE3  Benchmark under the published conditions (Table 3).
%   Benchmark mode: lower voltage limit 0.90 pu, budget 1.10 x substation
%   reactive demand, candidate set extended with the buses of the published
%   plans. For each network: 30 runs of standard PSO and of PSO-harmony
%   search (seeds 1 to 30), and the loss-only search (20 PSO runs, each
%   followed by local refinement). PSO and PSO-HS are compared by the paired
%   Wilcoxon signed-rank test on loss.
%   Writes results/table3_runs.csv and results/table3_summary.csv.
%   Run in MATLAB to reproduce the published numbers exactly: Octave's
%   random number generator gives a different stream for the same seed.
%   About 10 to 30 minutes in MATLAB.
here = fileparts(mfilename('fullpath')); addpath(fullfile(here, 'src'));
od = fullfile(here, 'results'); if ~exist(od, 'dir'), mkdir(od); end
cfg = config_fpso(); cfg.benchmark.on = true; cfg = apply_benchmark_mode(cfg);
fis = fis_init(cfg); lvl = cfg.nominal_idx;
runs = {}; summ = {};
for cn = {'case33bw', 'case69'}
    cfg.networks = cn; specs = network_registry(cfg);
    cs = prepare_cases(specs(1), cfg); ext = cs.net.ext_bus;
    fprintf('\n%s: %d candidates, budget %.0f kVAr\n', cn{1}, cs.M, cs.Q_budget);
    % best published plan in this power flow (standard data)
    P = published_plans(cn{1}); bestpub = Inf; bestname = '';
    pubL = zeros(numel(P), 1); pubQ = zeros(numel(P), 1);
    for i = 1:numel(P)
        Q = zeros(cs.net.nb, 1);
        for j = 1:numel(P(i).bus), Q(ext == P(i).bus(j)) = P(i).kvar(j); end
        pf = bfs_powerflow(cs.net, cfg.levels(lvl), Q, cfg);
        pubL(i) = pf.Ploss_kW; pubQ(i) = sum(P(i).kvar);
        if pf.Ploss_kW < bestpub
            bestpub = pf.Ploss_kW; bestname = [P(i).source ' ' P(i).method];
        end
    end
    L = zeros(30, 2); K = zeros(30, 2); names = {'PSO', 'PSO-HS'};
    for m = 1:2
        for s = 1:30
            if m == 1, o = pso_optimise(cs, cfg, fis, 'PSO', s); else, o = psohs_optimise(cs, cfg, fis, s); end
            on = o.Qcand > 0;
            L(s,m) = o.ev.pf.Ploss_kW; K(s,m) = sum(o.Qcand);
            runs(end+1,:) = {cn{1}, names{m}, s, L(s,m), K(s,m), min(o.ev.pf.Vm), o.CV_check == 0, ...
                sprintf('%d ', ext(cs.cand(on))), sprintf('%d ', o.Qcand(on))}; %#ok<AGROW>
            if mod(s, 10) == 0, fprintf('  %s: %d of 30 runs done\n', names{m}, s); end
        end
        % plans dominated on (loss, installed kVAr) by at least one published plan
        ndom = 0;
        for s = 1:30
            d = (pubL <= L(s,m)) & (pubQ <= K(s,m)) & ((pubL < L(s,m)) | (pubQ < K(s,m)));
            ndom = ndom + any(d);
        end
        fprintf('%-7s best %.2f kW, median %.2f kW, median %.0f kVAr, runs below best published %d of 30, dominated by a published plan %d of 30\n', ...
            names{m}, min(L(:,m)), median(L(:,m)), median(K(:,m)), sum(L(:,m) < bestpub - 1e-9), ndom);
        summ(end+1,:) = {cn{1}, names{m}, min(L(:,m)), median(L(:,m)), median(K(:,m)), sum(L(:,m) < bestpub - 1e-9), max(L(:,m)), ndom}; %#ok<AGROW>
    end
    [p, ~, ~] = signrank_test(L(:,1), L(:,2));
    fprintf('Paired signed-rank test on loss, PSO vs PSO-HS: p = %.3f\n', p);
    fprintf('Best published plan: %s, %.2f kW\n', bestname, bestpub);
    fprintf('  Loss-only search running (several minutes)...\n');
    U = utopia_probe(cs, cfg, fis, lvl);
    fprintf('Loss-only search: %.2f kW (%.0f kVAr)\n', U(lvl).Ploss_min_kW, U(lvl).Q_kvar);
    summ(end+1,:) = {cn{1}, 'Best published', bestpub, NaN, NaN, NaN, NaN, NaN};
    summ(end+1,:) = {cn{1}, 'Loss-only search', U(lvl).Ploss_min_kW, NaN, U(lvl).Q_kvar, NaN, NaN, NaN};
    summ(end+1,:) = {cn{1}, 'Signed-rank p (loss; PSO vs PSO-HS)', p, NaN, NaN, NaN, NaN, NaN};
end
write_csv(fullfile(od, 'table3_runs.csv'), {'network','method','seed','loss_kW','installed_kvar','Vmin_pu', ...
    'feasible','buses','kvar'}, runs);
write_csv(fullfile(od, 'table3_summary.csv'), {'network','method_or_item','best_or_value','median_loss_kW', ...
    'median_kvar','runs_below_best_published','worst_loss_kW','dominated_by_published'}, summ);
end
