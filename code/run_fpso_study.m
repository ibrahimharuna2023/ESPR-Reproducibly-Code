function R = run_fpso_study(cfg)
%RUN_FPSO_STUDY  Execute the full Chapter Three simulation (Table 3.10).
%   R = run_fpso_study() uses config_fpso. Pass a modified cfg to run a
%   reduced study (see run_quick_test). Completed runs are saved one file
%   per run and reloaded on restart, so an interrupted study resumes.
if nargin < 1, cfg = config_fpso(); end
here = fileparts(mfilename('fullpath')); addpath(fullfile(here, 'src'));
check_setup(true);
if ~exist(cfg.results_dir, 'dir'), mkdir(cfg.results_dir); end
fis = fis_init(cfg);
specs = network_registry(cfg);
fprintf('FPSO study: %d network(s) [%s], %d seeds, Npop %d, Tmax %d, constraint mode %s\n', numel(specs), ...
    strjoin({specs.name}, ', '), numel(cfg.seeds), cfg.pso.Npop, cfg.pso.Tmax, cfg.constraint.mode);
for n = 1:numel(specs)
    name = specs(n).name;
    fprintf('\n=== %s (%s: %s) ===\n', name, specs(n).kind, specs(n).source);
    cs = prepare_cases(specs(n), cfg);                       % Section 3.4
    R.net(n).name = name; R.net(n).cs = cs;
    nd = fullfile(cfg.results_dir, name); if ~exist(nd,'dir'), mkdir(nd); end
    % ---------------- Feasibility probe ----------------
    if cfg.probe.run
        f = fullfile(nd, 'feasibility_probe.mat');
        if exist(f, 'file'), tmp = load(f); pr = tmp.pr;
        else, pr = feasibility_probe(cs, cfg, fis); save(f, 'pr'); end
        R.net(n).probe = pr;
    end
    % optimiser settings for this network (compliance is always judged with cfg)
    cfgn = cfg; R.net(n).cv_tol = cfg.constraint.cv_tol;
    if cfg.probe.run && ~pr(1).reachable && strcmp(cfg.constraint.unreachable, 'probe_tolerance')
        cfgn.constraint.cv_tol = pr(1).min_violation_pu / (cfg.Vmax - cfg.Vmin) * (1 + 1e-6);
        R.net(n).cv_tol = cfgn.constraint.cv_tol;
        fprintf('  Band unreachable: violation tolerance set to CV = %.4g for the search.\n', cfgn.constraint.cv_tol);
    end
    % ---------------- Utopia probe for FIS input scaling ----------------
    if strcmp(cfg.fis.input_scaling, 'utopia')
        uf = 'utopia_probe.mat'; if isfield(cfg.utopia, 'refine') && cfg.utopia.refine, uf = 'utopia_probe_u2.mat'; end
        f = fullfile(nd, uf);
        if exist(f, 'file'), tmp = load(f); U = tmp.U;
        else, U = utopia_probe(cs, cfgn, fis); save(f, 'U'); end
        cs.utopia = U; R.net(n).cs = cs;
    end
    % ---------------- FIS calibration before planning (Section 3.6.8) ----------------
    R.net(n).calib = [];
    if strcmp(cfg.fis.tuning, 'calibrate')
        f = fullfile(nd, sprintf('fis_calibration_%s%s.mat', cfg.fis.input_scaling, repmat('_u2', 1, isfield(cfg.utopia,'refine') && cfg.utopia.refine)));
        if exist(f, 'file'), tmp = load(f); th = tmp.th; rp = tmp.rp;
        else, [th, rp] = calibrate_fis(cs, cfgn, fis); save(f, 'th', 'rp'); end
        cs.th_fixed = th; R.net(n).cs = cs; R.net(n).calib = rp;
    end
    tag = cfg.constraint.mode;
    if strcmp(cfg.fis.input_scaling, 'utopia'), tag = [tag '_utopia']; end
    tag = [tag '_' cfg.fis.tuning];
    if isfield(cfg.utopia, 'refine') && cfg.utopia.refine, tag = [tag '_u2']; end
    if cfgn.constraint.cv_tol > 0, tag = sprintf('%s_tol', tag); end
    if isfield(cfg, 'benchmark') && cfg.benchmark.on, tag = [tag '_bm']; end
    % ---------------- Stage 1 (Section 3.8.2) ----------------
    methods = {'FPSO','PSO','PSOHS'};
    if isfield(cfg, 'joint_comparison') && cfg.joint_comparison, methods{end+1} = 'FPSO_joint'; end
    for mi = 1:numel(methods)
        files = arrayfun(@(s) fullfile(nd, sprintf('%s_%s_z%d_seed%02d.mat', methods{mi}, tag, cfg.z_main, s)), cfg.seeds, 'UniformOutput', false);
        todo = find(~cellfun(@(f) exist(f, 'file') == 2, files));
        meth = methods{mi}; sd = cfg.seeds;
        if cfg.parallel
            parfor q = 1:numel(todo)
                save_run(files{todo(q)}, stage1_run(cs, cfgn, fis, meth, sd(todo(q))));
            end
        else
            for q = 1:numel(todo)
                save_run(files{todo(q)}, stage1_run(cs, cfgn, fis, meth, sd(todo(q))));
            end
        end
        for k = 1:numel(cfg.seeds)
            s = cfg.seeds(k); tmp = load(files{k}); out = tmp.out;
            cm = conv_metrics(out.hist, cfg); out.t_last = cm.t_last; out.t_within1 = cm.t_within1; out.t_feasible = cm.t_feasible;
            R.net(n).stage1.(methods{mi})(s) = out;
            fprintf('  %-6s seed %2d  Ploss %.2f kW  Vmin %.4f  time %.1f s\n', methods{mi}, s, out.ev.pf.Ploss_kW, min(out.ev.pf.Vm), out.time);
        end
    end
    % ---------------- Fixed-plan evaluation at every level ----------------
    for mi = 1:numel(methods)
        for s = cfg.seeds
            o = R.net(n).stage1.(methods{mi})(s);
            for l = 1:numel(cfg.levels)
                R.net(n).fixed.(methods{mi})(s,l) = perf_metrics(cs, cfg, l, o.Qcand);
            end
        end
    end
    % ---------------- Stage 2 (Section 3.8.3) ----------------
    for s = cfg.seeds
        o = R.net(n).stage1.FPSO(s);
        for l = 1:numel(cfg.levels)
            sw = stage2_switch(cs, cfg, fis, l, o.Qcand, o.th);
            sw.metrics = perf_metrics(cs, cfg, l, sw.Q);
            R.net(n).stage2(s,l) = sw;
        end
    end
    % ---------------- Weight sensitivity (Section 3.11.6) ----------------
    for z = cfg.z_sensitivity
        for s = cfg.seeds
            f = fullfile(nd, sprintf('PSO_%s_z%d_seed%02d.mat', tag, z, s));
            if exist(f,'file'), tmp = load(f); out = tmp.out;
            else, out = pso_optimise(cs, cfgn, fis, 'PSO', s, z); save(f, 'out'); end
            R.net(n).sens.(sprintf('z%d', z))(s) = perf_metrics(cs, cfg, cfg.nominal_idx, out.Qcand, z);
        end
    end
end
save(fullfile(cfg.results_dir, 'all_results.mat'), 'R', 'cfg');
analyse_results(R, cfg, fis);
if cfg.make_plots
    try, plot_results(R, cfg); catch err, warning('Plotting skipped: %s', err.message); end
end
print_summary(R, cfg);
fprintf('\nDone. Results in %s\n', cfg.results_dir);
end
