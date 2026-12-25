%RUN_BENCHMARK_TEST  Reduced end-to-end check of benchmark mode (minutes).
%   NOT for thesis results: 2 seeds, 20 particles, 30 iterations.
cfg = config_fpso();
cfg.benchmark.on = true;
cfg = apply_benchmark_mode(cfg);
here = fileparts(mfilename('fullpath'));
cfg.networks = {'case33bw', 'case69'};
cfg.seeds = 1:2; cfg.probe.seeds = 1; cfg.utopia.seeds = 1; cfg.calib.Tmax = 10; cfg.calib.K = 60;
cfg.pso.Npop = 20; cfg.pso.Tmax = 30;
cfg.results_dir = fullfile(here, 'results_benchmark_test');
R = run_fpso_study(cfg);
benchmark_report('all', cfg);
