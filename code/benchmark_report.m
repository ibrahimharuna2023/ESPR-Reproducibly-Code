%BENCHMARK_REPORT  Chapter 4 benchmark tables (benchmark mode).
%   Run after run_fpso_study with cfg.benchmark.on = true. Reads the
%   benchmark results and writes, into the benchmark results folder:
%     benchmark_methods.csv    best and median FPSO and PSO plans per network
%                              (among plans feasible under the relaxed limit)
%     benchmark_published.csv  published plans evaluated in this power flow
%   Every row reports compliance with the relaxed limit used in the search
%   and with the thesis band (cfg.report_band), so the tables stay honest.
%   The published plans are also evaluated without benchmark mode, so this
%   script can be run on its own: benchmark_report('published')
%   An optional second argument passes a configuration instead of
%   config_fpso (used by the reduced test run_benchmark_test).
function benchmark_report(mode, cfg)
if nargin < 1, mode = 'all'; end
if nargin < 2, cfg = config_fpso(); end
if ~cfg.benchmark.on && ~strcmp(mode, 'published')
    error('benchmark_report:off', 'Set cfg.benchmark.on = true in config_fpso, or call benchmark_report(''published'').');
end
band = cfg.report_band; lvl = cfg.nominal_idx;
if ~exist(cfg.results_dir, 'dir'), mkdir(cfg.results_dir); end
% ---------- published plans in this power flow ----------
rows = {};
specs = network_registry(cfg);
for k = 1:numel(specs)
    cs = prepare_cases(specs(k), cfg); net = cs.net; nm = net.name;
    P = published_plans(nm);
    for i = 1:numel(P)
        Q = zeros(net.nb, 1);
        for j = 1:numel(P(i).bus), Q(find(net.ext_bus == P(i).bus(j), 1)) = P(i).kvar(j); end
        pf = bfs_powerflow(net, cfg.levels(lvl), Q, cfg);
        lri = (cs.base(lvl).Ploss0 - pf.Ploss) / cs.base(lvl).Ploss0 * 100;
        rows(end+1,:) = {nm, P(i).method, P(i).source, sprintf('%d ', P(i).bus), sprintf('%d ', P(i).kvar), ...
            sum(P(i).kvar), P(i).reported_kW, pf.Ploss_kW, lri, min(pf.Vm), ...
            min(pf.Vm) >= cfg.Vmin - 1e-9 && max(pf.Vm) <= cfg.Vmax + 1e-9, ...
            min(pf.Vm) >= band(1) - 1e-9 && max(pf.Vm) <= band(2) + 1e-9, P(i).note}; %#ok<AGROW>
    end
end
write_csv(fullfile(cfg.results_dir, 'benchmark_published.csv'), {'network','method','source','buses','kvar', ...
    'total_kvar','reported_loss_kW','loss_this_powerflow_kW','LRI_pct','Vmin_pu','meets_search_limits', ...
    'meets_thesis_band','note'}, rows);
fprintf('Published plans written to %s\n', fullfile(cfg.results_dir, 'benchmark_published.csv'));
if strcmp(mode, 'published'), return; end
% ---------- FPSO and PSO plans from the benchmark-mode study ----------
f = fullfile(cfg.results_dir, 'all_results.mat');
if ~exist(f, 'file'), error('benchmark_report:missing', 'Run run_fpso_study in benchmark mode first (%s not found).', f); end
S = load(f); R = S.R;
rows = {};
for n = 1:numel(R.net)
    nm = R.net(n).cs.net.name; ext = R.net(n).cs.net.ext_bus;
    for meth = {'FPSO', 'PSO'}
        M = R.net(n).fixed.(meth{1})(cfg.seeds, lvl);
        O = R.net(n).stage1.(meth{1})(cfg.seeds);
        ok = find([M.compliant]);                 % feasible under the relaxed limit
        if isempty(ok), continue; end
        [~, ord] = sort([M(ok).Ploss_kW]);
        picks = {'best', ok(ord(1)); 'median', ok(ord(ceil(numel(ok)/2)))};
        for p = 1:2
            s = picks{p,2}; q = O(s).Qcand; c = R.net(n).cs.cand; on = q > 0;
            rows(end+1,:) = {nm, meth{1}, picks{p,1}, cfg.seeds(s), sprintf('%d ', ext(c(on))), sprintf('%d ', q(on)), ...
                M(s).Qtot_kvar, M(s).Ploss_kW, M(s).LRI, M(s).Vmin, ...
                M(s).Vmin >= band(1) - 1e-9 && M(s).Vmax <= band(2) + 1e-9, numel(ok)}; %#ok<AGROW>
        end
    end
end
write_csv(fullfile(cfg.results_dir, 'benchmark_methods.csv'), {'network','method','plan','seed','buses','kvar', ...
    'total_kvar','loss_kW','LRI_pct','Vmin_pu','meets_thesis_band','runs_feasible_relaxed'}, rows);
fprintf('FPSO and PSO benchmark plans written to %s\n', fullfile(cfg.results_dir, 'benchmark_methods.csv'));
end
