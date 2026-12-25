# MATLAB code

Version 11 of the study code. The easiest way to run it is `run_all` in the repository root, which sets the paths and checks every result against the paper. The scripts below can also be run from this folder, with MATPOWER 7.1 or later installed (`install_matpower`). No other toolbox is needed.

## Reproducing the paper

| Script | Reproduces | Time (MATLAB) |
|---|---|---|
| `reproduce_table2.m` | Table 1 (base cases, including the line 7–8 variants) and Table 2 (13 published plans under both capacitor models, on each study's own data and on the standard data) | Seconds |
| `reproduce_table3.m` | Table 3: 30 runs each of standard PSO and PSO–harmony search, the loss-only search, the paired signed-rank test, and the plans dominated by a published plan, in benchmark mode | 10–20 minutes |

Outputs go to `code/results/`: `table1_base_cases.csv`, `table2_published_plans.csv`, `table3_runs.csv` and `table3_summary.csv`.

**Use MATLAB.** Table 3 depends on random numbers, and MATLAB's `rng(seed,'twister')` gives the published values. GNU Octave produces a different random stream for the same seed, so in Octave the Table 3 statistics differ while the conclusions hold. Tables 1 and 2 are deterministic and give the same numbers in both.

**Tolerances.** The optimisers stop the power flow at 1e-6 pu. `reproduce_table2.m` converges to 1e-8 pu, so that every table value is fully converged. One value (Sultana and Roy, 147.25 kW) rounds to 147.24 at 1e-6.

## Main files

| File | Purpose |
|---|---|
| `config_fpso.m` | Every setting. Benchmark mode (`cfg.benchmark`) sets the 0.90 pu lower limit and the extended candidate sets used in Table 3 |
| `src/bfs_powerflow.m` | Backward–forward sweep based on the BIBC matrix, constant-susceptance capacitors, tolerance 1e-6 pu |
| `src/prepare_cases.m`, `src/load_network.m` | Radial ordering, base cases, loss-sensitivity candidate buses, capacitor budget |
| `src/eval_solution.m`, `src/fitness.m`, `src/rank_weights.m` | Loss, voltage deviation and compensation terms, rank-exponent weights (z = 2) |
| `src/is_better.m`, `src/rank_worst.m` | Deb's feasibility rules |
| `src/pso_optimise.m` | Standard PSO (also used by the loss-only search) |
| `src/psohs_optimise.m` | PSO–harmony search hybrid |
| `src/utopia_probe.m`, `src/local_refine.m` | Loss-only search: 20 PSO runs, each followed by deterministic local refinement |
| `src/published_plans.m` | The 13 published plans, with buses, ratings and reported losses |
| `src/signrank_test.m` | Wilcoxon signed-rank test |
| `benchmark_report.m` | Published plans in this power flow (`benchmark_report('published')`) |
| `tests/verify_all.m` | 41 unit tests: power flow against MATPOWER Newton–Raphson, statistics, constraint rules |

The remaining files belong to the wider study the paper draws on (a fuzzy-logic PSO method with adaptive switching). They are not needed for the paper's tables. `README_full_study.md` documents them.
