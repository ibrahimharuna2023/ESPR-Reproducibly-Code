function cfg = apply_benchmark_mode(cfg)
%APPLY_BENCHMARK_MODE  Switch the study to the published-benchmark footing
%   when cfg.benchmark.on is true (see config_fpso). Otherwise unchanged.
if ~isfield(cfg, 'benchmark') || ~cfg.benchmark.on, return; end
cfg.Vmin = cfg.benchmark.Vmin;
cfg.Vmax = cfg.benchmark.Vmax;
cfg.joint_comparison = false;
cfg.z_sensitivity = [];          % weight-sensitivity runs are not needed here
cfg.results_dir = fullfile(fileparts(cfg.results_dir), 'results_benchmark');
fprintf('Benchmark mode: voltage limits %.2f-%.2f pu, extra candidate buses added, results in %s\n', ...
    cfg.Vmin, cfg.Vmax, cfg.results_dir);
end
