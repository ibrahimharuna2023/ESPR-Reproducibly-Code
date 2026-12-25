function cfg = config_fpso()
%CONFIG_FPSO  Single source of truth for every setting in Chapter Three.
%   Every value below maps to a table or equation in Chapter Three.
%   Items marked TODO concern the wider FPSO study only. They do not affect
%   the paper's tables (reproduce_table2.m, reproduce_table3.m).
%   Do not change any value after the final runs have started.

%% ---------------- Networks (Section 3.3.1, Table 3.2) ----------------
% Networks are loaded dynamically. cfg.networks may be:
%   'auto'  : the built-in benchmarks below PLUS every network found in the
%             folder cfg.network_dir (see networks/README_networks.md), or
%   a cell array mixing any of:
%             - a MATPOWER case name on the path, e.g. 'case33bw'
%             - a path to a MATPOWER case file, e.g. 'networks/case_x.m'
%             - a path to a CSV network folder, e.g. 'networks/nigeria_feeder'
% A network added at any time is picked up on the next run. Completed runs
% of other networks are reloaded, so only the new network is computed.
cfg.networks = 'auto';
cfg.builtin_networks = {'case33bw', 'case69'};
cfg.network_dir = fullfile(fileparts(mfilename('fullpath')), 'networks');

%% ---------------- Loading levels (Equation 3.2) ----------------------
cfg.levels       = [0.50 1.00 1.25];
cfg.level_names  = {'light','nominal','heavy'};
cfg.nominal_idx  = 2;          % Stage 1 planning level
cfg.heavy_idx    = 3;          % maximum demand level (Equation 3.22)

%% ---------------- Capacitor data (Equation 3.1) ----------------------
cfg.S = [0 50 100 150 200 300 400 500 600 800 1000 1200 1500 2000];   % kVAr
cfg.Qmax = 2000;               % kVAr, upper bound of continuous rating gene
cfg.T_life = 10;               % years

%% ---------------- Candidate buses (Equation 3.4) ---------------------
cfg.cand_fraction = 0.3;       % M = round(0.3 * number of non-slack buses)

%% ---------------- Power flow (Section 3.5.1) -------------------------
cfg.pf.tol     = 1e-6;         % pu, max change in |V| between iterations
cfg.pf.maxit   = 100;
cfg.pf.J_fail  = 1e6;          % fitness for non-converged power flow

%% ---------------- Limits and constraint handling (Sections 3.5.5, 3.5.6) --
cfg.Vmin = 0.95; cfg.Vmax = 1.05;
% 'feasibility' : Deb's feasibility rules (Deb, 2000), no penalty coefficient.
%                 Feasible beats infeasible, feasible solutions are compared
%                 by fitness, infeasible ones by total normalised violation CV.
% 'penalty'     : legacy quadratic penalty with lambda_v and lambda_c
%                 (kept for comparison only).
cfg.constraint.mode = 'feasibility';
cfg.lambda_v = 1000;           % used only in 'penalty' mode
cfg.lambda_c = 100;            % used only in 'penalty' mode
cfg.constraint.cv_tol = 0;     % CV <= cv_tol counts as feasible
% If the feasibility probe shows the band cannot be met on a network:
% 'none'            : keep strict rules (search then minimises violation only)
% 'probe_tolerance' : treat solutions whose violation is no worse than the
%                     best the probe could reach as feasible, so the search
%                     optimises the objective among the least-violating plans.
%                     The tolerance used is reported per network. Compliance
%                     in all result tables is still judged strictly.
cfg.constraint.unreachable = 'none';   % TODO decide
% Feasibility probe (run before Stage 1): finds the best voltage the
% candidate set can reach, within and without the budget.
cfg.probe.run   = true;
cfg.probe.seeds = 1:5;

%% ---------------- Capacitor budget (Equation 3.8) -------------------
% The budget is a function of the reactive power the network demands, so
% one rule applies to every network, including networks added later:
%     Q_budget = beta * Q_basis
%   basis 'substation' : reactive power drawn at the substation in the
%                        uncompensated nominal-load case (load + losses)
%   basis 'load'       : total nominal reactive load
% beta is fixed once for the whole study, before the final runs. It must
% not be tuned per network. The feasibility probe reports the ratio each
% network needs (beta_required), so the margin is visible.
% Evidence from the probe (Octave tests): beta_required = 0.862 (IEEE 33-bus)
% and 1.019 (IEEE 69-bus) on the substation basis.
% F3 = installed kVAr / Q_budget, which equals C_ann / C_B for any price.
cfg.budget.basis = 'substation';
cfg.budget.beta  = 1.10;      % budget = 1.10 x uncompensated substation reactive demand (as in the paper)
cfg.budget.kvar  = NaN;       % optional fixed budget in kVAr (overrides beta)
% Reference for the FIS cost input x3 = installed kVAr / cost reference.
% 'budget' : same as the constraint (x3 = F3). Compliant plans that need
%            most of the budget then all read as Very High cost.
% number k : cost reference = k * Q_basis, separate from the constraint.
cfg.budget.fis_cost_ref = 'budget';   % TODO decide (see README Section 6)
                              % for a Naira budget C_B: kvar = C_B*T_life/C_u

%% ---------------- Weights (Equation 3.10, Table 3.5) -----------------
cfg.z_main = 2;
cfg.z_sensitivity = [1 3];

%% ---------------- FIS (Section 3.6) ----------------------------------
cfg.fis.peaks0  = [0 0.25 0.50 0.75 1];   % initial input peaks (Table 3.6)
cfg.fis.out_peaks = [0 0.25 0.50 0.75 1];% fixed output peaks (Section 3.6.4)
cfg.fis.delta   = 0.05;                   % minimum peak gap
cfg.fis.ngrid   = 1001;                   % centroid grid points
% Scaling of the loss and voltage inputs of the FIS (x1, x2):
% 'base'   : x = F (normalised by the uncompensated base case only)
% 'utopia' : ideal-nadir normalisation, x = (F - F_ideal)/(1 - F_ideal),
%            where F_ideal is the best value found by minimising that term
%            alone, within the budget, at each loading level (utopia probe).
%            The base case is the nadir (x = 1), the ideal point is x = 0.
cfg.fis.input_scaling = 'utopia';
% How PSO tunes the input membership functions (Objective iv):
% 'calibrate' : before planning, PSO tunes the peaks to maximise Pareto-
%               dominance consistency on a fixed set of sample plans; the
%               FIS is then frozen for Stage 1 and Stage 2. The score cannot
%               be gamed, because the plans being scored are fixed.
% 'joint'     : peaks tuned in the same particle as the plan (earlier
%               design). The swarm can then raise its own score by reshaping
%               the FIS. Kept for the ablation comparison only.
% 'none'      : uniform initial peaks, no tuning.
cfg.fis.tuning = 'calibrate';
cfg.calib.K = 150;             % sample plans per network
cfg.calib.train_frac = 0.7;    % share used for tuning, rest held out
cfg.calib.Npop = 20; cfg.calib.Tmax = 50;
cfg.calib.seed = 1;
cfg.utopia.seeds = 1:20;       % more seeds: the single-term search is unreliable on the 69-bus system
cfg.utopia.refine = true;       % deterministic local refinement of every seed's best plan (local_refine)
% The ideal value is still a search estimate: an upper bound on the true
% ideal. Plans found later that beat it are counted in utopia_check.csv.
% Joint-tuning comparison (RQ4): FPSO is also run with the membership peaks
% in the particle, on the same seeds, and compared with the calibrated FIS.
cfg.joint_comparison = true;
% Primary rule base, Table 3.7 (rows = loss VL..VH, cols = voltage VL..VH)
% 1 = VP, 2 = P, 3 = A, 4 = G, 5 = E
cfg.fis.base_rules = [5 5 4 4 3;
                      5 4 4 3 2;
                      4 4 3 2 2;
                      4 3 2 2 1;
                      3 2 2 1 1];
cfg.fis.cost_shift = [2 1 0 -1 -2];       % Table 3.8, cost VL..VH

%% ---------------- PSO (Section 3.7, Table 3.9) -----------------------
cfg.pso.Npop  = 50;
cfg.pso.Tmax  = 200;
cfg.pso.wmax  = 0.9;  cfg.pso.wmin = 0.4;
cfg.pso.c1    = 2.0;  cfg.pso.c2 = 2.0;
cfg.pso.vmax_Q   = 500;     % kVAr
cfg.pso.vmax_mf  = 0.25;
cfg.pso.vmax_bin = 4;
cfg.pso.stall_iters = 10;
cfg.pso.stall_frac  = 0.20;
cfg.seeds = 1:30;

%% ---------------- PSO-HS (Section 3.8.4) -----------------------------
% Generic PSO-harmony search hybrid used in the paper (see
% src/psohs_optimise.m). It is not a reproduction of a published PSO-HS,
% so verified stays false and its internal results label is PSOHS_TEMPLATE.
cfg.psohs.verified = false;   % false: generic hybrid, not a reproduction of a published PSO-HS
cfg.psohs.HMCR = 0.9;         % harmony memory considering rate
cfg.psohs.PAR  = 0.3;         % pitch adjusting rate
cfg.psohs.bw_Q = 100;         % pitch bandwidth (kVAr)
cfg.psohs.hs_fraction = 0.2;  % share of particles improvised by HS each iteration

%% ---------------- Stage 2 (Section 3.8.3, Table 3.11) ----------------
cfg.s2.theta_max = 0.85;
cfg.s2.theta_min = 0.50;

%% ---------------- Convergence (Section 3.10.4) -----------------------
cfg.tconv_tol = 1e-4; cfg.tconv_window = 5;

%% ---------------- Statistics (Section 3.11) --------------------------
cfg.alpha = 0.05;
cfg.holm_scope = 'all';    % 'all' networks in one family (Chapter 3) or 'per_network'

%% ---------------- Economics (Table 3.3, Section 3.11.7) --------------
% Sources (checked October 2026). See README Section 12 for full citations.
% Exchange rate used by NERC in the July 2025 MYTO supplementary orders.
cfg.econ.fx_NGN_per_USD = 1566.49;
% Capacitor cost, installed (capacitor, switching, protection, mounting).
% No authoritative Nigerian price is published. Central value US$25/kVAr is
% an industry example of installed cost. Capacitor units alone cost about
% US$2-10/kVAr (NEPSI), and US$5/kVAr is a value used in the optimisation
% literature, kept as the low sensitivity case.
% REPLACE WITH A NIGERIAN SUPPLIER QUOTATION WHEN AVAILABLE.
cfg.econ.C_u_usd     = 25;
cfg.econ.C_u_usd_low = 5;
cfg.econ.C_u = cfg.econ.C_u_usd * cfg.econ.fx_NGN_per_USD;        % Naira per kVAr
% Demand tariff: NERC abolished fixed charges from February 2016, and
% maximum-demand classes (MD1, MD2) are billed per kWh only, so there is no
% Naira per kVA demand charge to save. The kVA reduction is still reported.
cfg.econ.T_d = 0;
% Energy cost of losses on the DisCo network = cost of energy delivered to
% the DisCo: generation N109.4/kWh + transmission, admin and TIF N10.61/kWh
% (NERC AEDC supplementary order, July 2025). Upper case: Band A allowed
% tariff N209.50/kWh (value of the energy if it could be sold).
cfg.econ.E_c     = 109.4 + 10.61;
cfg.econ.E_c_alt = 209.50;
% Hours per year at 50 %, 100 % and 125 % load. No Nigerian load-duration
% data are published. Durations follow a widely used capacitor-placement
% study (light 2000 h, nominal 5260 h, peak 1500 h; sum 8760 h). Its peak
% multiplier is 1.6, so applying 1500 h to the 125 % level is an assumption.
% Replace with the feeder's own load-duration data when available.
cfg.econ.hours = [2000 5260 1500];
% Supply availability: hours per day the feeder is energised. Read from a
% network's meta.csv (key supply_hours_per_day), default 24. Band A feeders
% are defined by at least 20 h per day of supply.
cfg.econ.default_supply_hours_per_day = 24;
cfg.econ.cost_variation = 0.20;  % +/- 20 % sensitivity on C_u

%% ---------------- Harmonics (Section 3.10.2) -------------------------
cfg.harmonics.available = false;   % no harmonic source data for benchmarks

%% ---------------- Output ---------------------------------------------
cfg.results_dir = fullfile(pwd, 'results');
cfg.make_plots  = true;
% Run independent seeds in parallel (MATLAB with Parallel Computing
% Toolbox: start a pool with parpool first). Results are identical to the
% sequential run because every run sets its own seed. Octave runs parfor
% loops sequentially, so the setting is harmless there.
cfg.parallel = false;

%% ---------------- Benchmark mode (Chapter 4 benchmark comparison) ----
% Published capacitor plans for the IEEE 33- and 69-bus systems leave some
% buses below 0.95 pu and use buses outside the FPSO candidate set. Benchmark
% mode re-runs the study on the same footing as those papers, so FPSO's
% search can be compared like for like. Set cfg.benchmark.on = true to use it.
%   - the lower voltage limit is relaxed to cfg.benchmark.Vmin (about the
%     level the published plans reach)
%   - the buses the published plans use are added to the candidate set
%   - results go to a separate folder, and the joint-tuning runs are skipped
% Compliance with the thesis band (cfg.report_band) is still reported for
% every plan, so the tables show which plans would meet 0.95-1.05 pu.
cfg.benchmark.on   = false;
cfg.benchmark.Vmin = 0.90;      % pu
cfg.benchmark.Vmax = 1.05;      % pu (published plans stay well below this)
cfg.benchmark.extra_cand.case33bw = [8 15 16 18 25 26 31 32];   % external bus numbers
cfg.benchmark.extra_cand.case69   = [11 18 21 22 62];
cfg.report_band = [0.95 1.05];  % thesis band, reported in every mode
cfg = apply_benchmark_mode(cfg);

end
