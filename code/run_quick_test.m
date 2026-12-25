%RUN_QUICK_TEST  Reduced end-to-end run to check the pipeline (minutes).
%   NOT for thesis results: 3 seeds, 20 particles, 30 iterations.
%   Uses the IEEE 33-bus case from MATPOWER and the same network read from
%   the CSV example folder, to exercise both input routes.
cfg = config_fpso();
here = fileparts(mfilename('fullpath'));
cfg.networks = {'case33bw'};
cfg.seeds = 1:3; cfg.probe.seeds = 1; cfg.utopia.seeds = 1:2; cfg.calib.Tmax = 10; cfg.calib.K = 60;
cfg.pso.Npop = 20; cfg.pso.Tmax = 30;
cfg.results_dir = fullfile(here, 'results_quick_test');
R = run_fpso_study(cfg);
