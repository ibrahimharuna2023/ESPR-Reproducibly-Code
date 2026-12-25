function T = benchmark_timing(cfg)
%BENCHMARK_TIMING  Computation times for Chapter 4, separated by role:
%   operational (Stage 2 decision, per action) and offline (Stage 1).
%   Writes results/timing.csv. Run on the machine named in Table 3.4.
if nargin < 1, cfg = config_fpso(); end
here = fileparts(mfilename('fullpath')); addpath(fullfile(here, 'src'));
if ~exist(cfg.results_dir, 'dir'), mkdir(cfg.results_dir); end
fis = fis_init(cfg); specs = network_registry(cfg); rows = {};
th = repmat(cfg.fis.peaks0(2:4), 1, 3);
for n = 1:numel(specs)
    cs = prepare_cases(specs(n), cfg); nm = cs.net.name;
    Qb = zeros(cs.net.nb,1); Qb(cs.cand(1:3)) = [600 300 300];
    rep = 200;
    tic; for k = 1:rep, bfs_powerflow(cs.net, 1, Qb, cfg); end; tPF = toc/rep;
    tic; for k = 1:rep, fis_eval(fis, [0.7 0.3 0.6], th); end; tFIS = toc/rep;
    % worst case for Stage 2: heavily over-compensated plan at light load
    Qp = zeros(cs.M,1); Qp(1:min(5,cs.M)) = cfg.S(end-(0:min(5,cs.M)-1));
    tic; for k = 1:10, s2 = stage2_switch(cs, cfg, fis, 1, Qp, th); end; tS2 = toc/10;
    o1 = pso_optimise(cs, cfg, fis, 'FPSO', 1);
    o2 = pso_optimise(cs, cfg, fis, 'PSO', 1);
    rows(end+1,:) = {nm, 'operational', 'power flow solve (simulation only; measured in operation)', tPF*1e3, 'ms'}; %#ok<AGROW>
    rows(end+1,:) = {nm, 'operational', 'FIS evaluation (one switching check)', tFIS*1e3, 'ms'}; %#ok<AGROW>
    rows(end+1,:) = {nm, 'operational', sprintf('Stage 2 decision, worst case tested (%d actions)', s2.n_actions), tS2*1e3, 'ms'}; %#ok<AGROW>
    rows(end+1,:) = {nm, 'offline', sprintf('Stage 1 FPSO run (%d evaluations)', o1.fe), o1.time, 's'}; %#ok<AGROW>
    rows(end+1,:) = {nm, 'offline', sprintf('Stage 1 standalone PSO run (%d evaluations)', o2.fe), o2.time, 's'}; %#ok<AGROW>
    fprintf('%s: PF %.2f ms | FIS %.2f ms | Stage 2 worst case %.1f ms | FPSO run %.1f s | PSO run %.1f s\n', ...
        nm, tPF*1e3, tFIS*1e3, tS2*1e3, o1.time, o2.time);
end
write_csv(fullfile(cfg.results_dir, 'timing.csv'), {'network','role','task','time','unit'}, rows);
T = rows;
end
