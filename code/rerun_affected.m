function rerun_affected(results_dir, step)
%RERUN_AFFECTED  Rerun only the parts affected by the October 2026 fixes,
%   reusing the saved Stage 1 plans in results_dir/all_results.mat.
%   Affected: utopia points (ideal-point defect), Stage 2 (stop-reason
%   logging, and PQ at levels whose ideal point changes), convergence
%   indicators (recomputed from the saved search histories), and the
%   analysis tables (paired comparison added). Not affected, not rerun:
%   base cases, feasibility probe, FIS calibration (nominal load only),
%   Stage 1 plans and fixed-plan metrics.
%   step = 'utopia' (all networks and levels, checkpointed per level),
%          'stage2', 'analyse', or 'all' (default).
if nargin < 1 || isempty(results_dir), results_dir = fullfile(pwd, 'results'); end
if nargin < 2, step = 'all'; end
here = fileparts(mfilename('fullpath')); addpath(fullfile(here, 'src'));
S = load(fullfile(results_dir, 'all_results.mat')); R = S.R; cfg = S.cfg;
cfg.results_dir = results_dir;
fis = fis_init(cfg);
seeds = cfg.seeds; L = numel(cfg.levels);
v2 = fullfile(results_dir, 'all_results_v2.mat');
if exist(v2, 'file'), T = load(v2); R = T.R; end
% ---------------- 1. utopia points ----------------
if any(strcmp(step, {'utopia','all'}))
    for n = 1:numel(R.net)
        cs = R.net(n).cs; nd = fullfile(results_dir, cs.net.name);
        Uold = cs.utopia; U = [];
        for l = 1:L
            f = fullfile(nd, sprintf('utopia_probe_v2_level%d.mat', l));
            if exist(f, 'file'), tmp = load(f); Ul = tmp.Ul;
            else, Ul = utopia_probe(cs, cfg, fis, l); Ul = Ul(l); save(f, 'Ul'); end
            % The defect affected only levels where no feasible plan exists.
            % Where the band is reachable, keep the saved value: it was used
            % by Stage 1 and calibration, and a rerun on another machine
            % reproduces it only to within the search's own variation.
            if strcmp(Ul.basis1, 'feasible') && strcmp(Ul.basis2, 'feasible')
                Ul.F1_rerun = Ul.F1min; Ul.F2_rerun = Ul.F2min;
                Ul.F1min = Uold(l).F1min; Ul.F2min = Uold(l).F2min; Ul.Ploss_min_kW = Uold(l).Ploss_min_kW;
                Ul.basis1 = 'feasible (saved value kept)'; Ul.basis2 = Ul.basis1;
            else
                Ul.F1_rerun = Ul.F1min; Ul.F2_rerun = Ul.F2min;
            end
            if isempty(U), U = Ul; else, U(l) = Ul; end %#ok<AGROW>
        end
        for l = 1:L
            fprintf('%s level %.2f: F1 ideal %.4f -> %.4f (%s), F2 ideal %.4f -> %.4f (%s)\n', cs.net.name, cfg.levels(l), ...
                Uold(l).F1min, U(l).F1min, U(l).basis1, Uold(l).F2min, U(l).F2min, U(l).basis2);
        end
        cs.utopia = U; R.net(n).cs = cs; R.net(n).utopia_old = Uold;
    end
    save(v2, 'R', 'cfg');
end
% ---------------- 2. Stage 2 with stop reasons ----------------
if any(strcmp(step, {'stage2','all'}))
    for n = 1:numel(R.net)
        cs = R.net(n).cs; old = R.net(n).stage2;
        for s = seeds
            o = R.net(n).stage1.FPSO(s);
            for l = 1:L
                sw = stage2_switch(cs, cfg, fis, l, o.Qcand, o.th);
                sw.metrics = perf_metrics(cs, cfg, l, sw.Q);
                sw.changed_plan = ~isequal(sw.Q(:), old(s,l).Q(:));
                new(s,l) = sw; %#ok<AGROW>
            end
        end
        R.net(n).stage2 = new; clear new
        fprintf('%s: Stage 2 rerun, switching outcome changed in %d of %d cases\n', cs.net.name, sum([R.net(n).stage2.changed_plan]), numel(seeds)*L);
    end
    % convergence indicators from the saved histories
    for n = 1:numel(R.net)
        for m = {'FPSO','PSO','PSOHS'}
            for s = seeds
                o = R.net(n).stage1.(m{1})(s); c = conv_metrics(o.hist, cfg);
                o.t_last = c.t_last; o.t_within1 = c.t_within1; o.t_feasible = c.t_feasible;
                st(s) = o; %#ok<AGROW>
            end
            R.net(n).stage1.(m{1}) = st; clear st
        end
    end
    save(v2, 'R', 'cfg');
end
% ---------------- 3. analysis tables ----------------
if any(strcmp(step, {'analyse','all'}))
    prev = fullfile(results_dir, 'previous_tables');
    if ~exist(prev, 'dir')
        mkdir(prev); f = dir(fullfile(results_dir, '*.csv'));
        for k = 1:numel(f), copyfile(fullfile(results_dir, f(k).name), prev); end
    end
    analyse_results(R, cfg, fis);
    print_summary(R, cfg);
end
end
