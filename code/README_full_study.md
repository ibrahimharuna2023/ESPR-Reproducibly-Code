# FPSO Power Factor Correction: Chapter Three Simulation Code

MATLAB code that executes the methodology of Chapter Three ("Rewritten to Best Practice"):
two-stage hybrid Fuzzy Logic–PSO (FPSO) capacitor planning and adaptive switching on radial
distribution networks, with standalone PSO and PSO-HS baselines, statistical comparison,
Stage 2 assessment and economic analysis.

Tested end to end on GNU Octave 8.4 with MATPOWER (development version). Written for MATLAB
R2016b or later. No toolbox is required beyond MATPOWER: the FIS, statistics and plotting
are coded directly.

## 1. Requirements

* MATLAB (R2016b or later) or GNU Octave (8.x)
* MATPOWER 7.1 or later, installed with `install_matpower`. MATPOWER supplies the network
  data (`case33bw`, `case69`, both from Baran & Wu) and the Newton-Raphson cross-check.
* PSAT is used for an independent cross-check only. That step is manual (Section 6).

## 2. Quick start

```matlab
cd FPSO_PFC
check_setup            % confirms MATPOWER and the case files are found
addpath tests
verify_all             % 41 unit tests: power flow, FIS, statistics, network input, constraint rules
run_quick_test         % reduced pipeline check, about 1 minute (NOT thesis results)
R = run_fpso_study;    % full study, Table 3.10 of Chapter Three
benchmark_timing       % operational and offline computation times (timing.csv)
```

Completed runs are saved one file per run in `results/<network>/` and reloaded on restart,
so an interrupted study resumes where it stopped.

## 3. Before the final runs (TODO list in `config_fpso.m`)

| Item | Where | Chapter 3 |
|---|---|---|
| Add the Nigerian feeder (CSV folder or MATPOWER file) to `networks/`. It is picked up automatically | `networks/README_networks.md` | 3.3.1 |
| Confirm the budget ratio β (default 1.10 × substation reactive demand) | `cfg.budget` | 3.5.3 |
| Replace the PSO-HS template with the method of Ibrahim et al. [12] and set `cfg.psohs.verified = true` | `src/psohs_optimise.m`, `cfg.psohs` | 3.8.4 |
| Capacitor cost, demand tariff, energy cost, hours per loading level | `cfg.econ` | Table 3.3 |
| Confirm the constraint-handling mode (default: Deb's feasibility rules) | `cfg.constraint.mode` | 3.5.6 |
| Read `feasibility_probe.csv` and decide how to report an unreachable voltage band | `results/` | 3.5.5 |

Freeze `config_fpso.m` before the final runs and archive it with the results.

## 4. Adding networks at any time

Networks are loaded dynamically. With `cfg.networks = 'auto'` (default), the study uses the
built-in IEEE 33-bus and 69-bus systems plus every network found in `networks/`:

* a CSV folder (`bus.csv`, `branch.csv`, `meta.csv`, physical units), or
* a MATPOWER case file.

The format, the checks the loader applies, a blank template (`networks/_TEMPLATE`) and a
worked example (`networks/_example_case33bw_csv`) are in `networks/README_networks.md`.
Any MATPOWER case can be exported to the CSV format with `mpc_to_csv`.
Adding a network later only computes that network, because completed runs of the others are
reloaded. Note that Holm correction across all networks (`cfg.holm_scope = 'all'`, as in
Chapter 3) changes the adjusted p-values when a network is added. Use `'per_network'` if each
network should form its own family.

## 5. Constraint handling

The default `cfg.constraint.mode = 'feasibility'` applies Deb's feasibility rules
(K. Deb, "An efficient constraint handling method for genetic algorithms," Computer Methods in
Applied Mechanics and Engineering, vol. 186, no. 2–4, pp. 311–338, 2000,
doi: 10.1016/S0045-7825(99)00389-8):

1. a feasible solution always beats an infeasible one;
2. between feasible solutions, the lower objective wins;
3. between infeasible solutions, the smaller total violation wins.

Total violation is normalised so voltage and budget are on one scale:
CV = Σ voltage violation / (Vmax − Vmin) + max(0, F3 − 1).
No penalty coefficient is needed, so the weak-penalty problem of the earlier version cannot
occur. The legacy quadratic penalty remains available as `'penalty'` for comparison. Results
files carry the mode in their names, so the two never mix.

A **feasibility probe** runs before Stage 1 on every network. It minimises voltage violation
alone, (1) on the candidate buses within the budget, (2) without the budget, and (3) on all
buses without the budget. If setting 1 cannot reach zero violation, no method in the study can
meet the voltage band, and that is reported as a property of the network rather than a failure
of an algorithm (`feasibility_probe.csv`).

## 6. Capacitor budget

The budget is a function of the reactive power each network demands, so one rule covers every
network, including networks added later:

  Q_budget = β × Q_basis

where Q_basis is, by default, the reactive power drawn at the substation in the uncompensated
nominal-load case (reactive load plus reactive losses). The alternative basis is the total
reactive load. β is fixed once for the whole study. Do not tune it per network, because the
budget would then become an output rather than a constraint.

The feasibility probe reports, for each network, the smallest compensation that meets the
voltage band and the corresponding β_required. In the Octave tests:

| Network | Substation reactive demand | Minimum compensation meeting the band | β_required |
|---|---|---|---|
| IEEE 33-bus | 2,435 kVAr | 2,100 kVAr | 0.862 |
| IEEE 69-bus | 2,797 kVAr | 2,850 kVAr | 1.019 |

β = 1.10 covers both benchmarks with margin. Recheck when the Nigerian feeder is added, and
report β_required for every network in Chapter 4.

## 7. Folder structure

```
FPSO_PFC/
  config_fpso.m        every setting, mapped to Chapter 3 tables and equations
  networks/            drop-in folder for additional networks (CSV or MATPOWER)
  run_fpso_study.m     full study (single entry point)
  run_quick_test.m     reduced pipeline check
  check_setup.m        dependency check
  src/                 all functions (listed in Section 5)
  tests/verify_all.m   unit tests
```

## 8. Code-to-methodology map

| Function | Chapter 3 |
|---|---|
| `network_registry`, `csv_to_mpc`, `mpc_to_csv` | 3.3.1 (dynamic network input) |
| `load_network`, `prepare_cases` | 3.4 Steps 1–8 (radial ordering, per-level references, LSF candidates, M = round(0.3 N_B)) |
| `bfs_powerflow` | 3.5.1, Eq. 3.5 (backward-forward sweep, constant-susceptance capacitors) |
| `nr_crosscheck` | 3.4 Step 4, Tier 1 (MATPOWER Newton-Raphson) |
| `eval_solution`, `fitness` | 3.5.3–3.5.7, Eqs. 3.6–3.13 |
| `is_better`, `rank_worst`, `feasibility_probe` | 3.5.6 (feasibility rules), 3.5.5 |
| `rank_weights` | Eq. 3.10, Table 3.5 |
| `fis_init`, `fis_eval`, `strong_partition`, `mf_repair` | 3.6, Eqs. 3.14–3.16, Tables 3.6–3.8 |
| `utopia_probe`, `calibrate_fis`, `calib_score` | 3.6.2 (ideal-nadir scaling), 3.6.8 (calibration) |
| `pso_optimise` | 3.7, Algorithm 3.1 (FPSO and standalone PSO) |
| `psohs_optimise` | 3.8.4 (TEMPLATE, see Section 3 above) |
| `stage2_switch` | 3.8.3, Algorithm 3.2, Table 3.11 |
| `perf_metrics`, `thd_check` | 3.10.1–3.10.2, Table 3.13 |
| `t_conv` | 3.10.4 |
| `ranksum_test`, `signrank_test`, `holm_adjust`, `vd_a12`, `spearman_rho` | 3.11.2–3.11.3 |
| `economics` | 3.11.7, Eqs. 3.21–3.24 |
| `analyse_results`, `plot_results` | 3.11, tables and figures for Chapter 4 |

## 9. Outputs (in `results/`)

| File | Content |
|---|---|
| `network_register.csv` | Every network used: source, size, base values, loads, M, substation reactive demand, budget, β |
| `feasibility_probe.csv` | Whether the band is reachable within the budget, and the minimum compensation and β each network needs |
| `base_cases.csv` | BFS and NR base-case loss, max voltage difference, Vmin, VDI, PF, M |
| `base_case_voltages.csv` | Bus voltages (BFS and MATPOWER NR) for the manual PSAT cross-check |
| `stage1_runs.csv` | Every Stage 1 run: fitness, PQ, metrics, evaluations, t_conv, time, plan, tuned peaks |
| `fixed_plan_all_levels.csv` | Every plan evaluated at 50/100/125 % load |
| `summary_stage1_nominal.csv` | Mean, s.d., min, max per method; non-compliant count |
| `stats_method_comparison.csv` | Rank-sum p, Holm-adjusted p, Vargha–Delaney A12 |
| `stage2_runs.csv`, `stats_stage2.csv` | Switching results, signed-rank tests, share reaching θ_min |
| `self_scoring_spearman.csv` | Spearman correlation of PQ with the common score F |
| `mf_tuned_peaks.csv` | Tuned membership function peaks (mean, s.d., range) |
| `weight_sensitivity.csv` | z = 1, 2, 3 results |
| `fitness_results.csv` | Every final plan broken into F1 (loss), F2 (voltage), F3 (cost), weighted terms, F, the method's own fitness J, PQ and CV |
| `fitness_summary.csv` | Mean, s.d., min and max of each fitness term per method |
| `cost_results.csv` | Every final plan: number of banks, bus locations, ratings, installed kVAr, budget used (%), and Naira investment and annual cost once C_u is supplied |
| `cost_summary.csv` | Mean installed kVAr, banks and budget use per method |
| `economic_drivers.csv` | Loss reduction (kW) at each loading level, peak kVA reduction, and kWh saved per year once hours are supplied. Fixed plans and FPSO with switching |
| `economics.csv` | Naira savings, net annual saving and payback, written once all prices are supplied |
| `fig_*.png` | Loss convergence, fitness convergence, fitness terms, cost against loss, membership functions, voltage profiles |

PSAT cross-check: load each network in PSAT, run its Newton-Raphson power flow at each
loading level, and compare the bus voltages with `base_case_voltages.csv`.

## 10. Verification results and findings from the test runs

**Verified.** BFS agrees with MATPOWER Newton-Raphson to better than 2e-7 pu at all three
loading levels on both networks, with and without capacitors. Base-case losses at nominal
load: 202.68 kW (IEEE 33-bus, Vmin 0.9131 pu) and 224.99 kW (IEEE 69-bus, Vmin 0.9092 pu).
Each run uses exactly 10,050 fitness evaluations.

**Run time (Octave 8.4, test machine).** Two time scales must be kept apart.

| Role | Task | IEEE 33-bus | IEEE 69-bus |
|---|---|---|---|
| Operational (Stage 2) | FIS evaluation, one switching check | about 0.4 ms | about 0.4 ms |
| Operational (Stage 2) | Complete switching decision, worst case tested (incl. simulated power flows) | 4 ms (2 actions) | 28 ms (17 actions) |
| Offline (Stage 1) | One FPSO planning run, 10,050 evaluations | 13 s | 16 s |
| Offline (Stage 1) | One standalone PSO run | 8 s | 9 s |

In operation, the power flow is replaced by SCADA measurements, so a switching decision costs
one FIS evaluation per step. Stage 1 is a planning study run once before installation. The full
thesis study (all runs on both benchmarks) takes roughly 50 minutes in Octave, less in MATLAB,
and less again with `cfg.parallel = true` and a parallel pool. Run `benchmark_timing` on the
machine named in Table 3.4 to produce `timing.csv` for Chapter 4.

**Findings that need a decision before the final runs:**

1. *The voltage penalty is too weak.* With λ_v = 1000 on squared per-unit violations, every
   full-budget run on both networks ended slightly below 0.95 pu (Vmin 0.945–0.950), because a
   0.005 pu violation costs only 0.025 in fitness. Raising λ_v to 1e6 gave a compliant FPSO
   solution on the 33-bus system, but not on the 69-bus system.
2. *0.95 pu may not be reachable on the 69-bus system with capacitors alone within the
   default budget.* Even with λ_v = 1e6, the best solutions reached about 0.9497 pu and exceeded
   the budget. Options: treat the voltage band as a reported compliance criterion rather than a
   hard constraint, raise the budget, or enlarge the candidate set. Whatever you choose, state
   it in Section 3.5.5 and report the compliance counts.
3. *The cost input drives the FIS strongly.* With the budget equal to total reactive demand,
   most useful plans fall in the High or Very High cost terms, which shift rule outputs down
   and keep PQ low (often below θ_min). Calibrate the budget deliberately, because it also
   determines whether Stage 2 can reach θ_min.
4. *Stage 2 works as designed at light load.* In the test runs it removed over-compensation at
   50 % load and roughly halved the loss of the fixed plan.
5. *The FIS loss input has too little spread on the 69-bus system.* With β = 1.10 every
   compliant plan reduces loss by only about 8 %, so loss / base loss lies between 0.92 and
   1.0 and the FIS reads every plan as High or Very High loss. In a single test run, FPSO then
   optimised voltage alone and returned a compliant plan with slightly more loss than the base
   case (225.8 against 225.0 kW), while standalone PSO reached 207.1 kW. A separate FIS cost
   reference (`cfg.budget.fis_cost_ref`) did not fix this. The input scaling of x1 needs a
   decision before the final runs.
6. *Watch the self-scoring risk.* Tuned peaks vary widely between runs. Use
   `self_scoring_spearman.csv` and `mf_tuned_peaks.csv` to report whether tuning tracks real
   network improvement.

## 11. Points where Chapter 3 text should match the code

* Budget penalty: the code uses λ_c · max(0, F3 − 1)², the normalised form of Eq. 3.11.
  Update Eq. 3.11 accordingly, since (C_ann − C_B)² in Naira would be on a very different scale.
* Q_eff in Eq. 3.3 is computed as the reactive power flow at the receiving end of the branch
  feeding bus i.
* F3 is computed as installed kVAr / budget kVAr, which equals C_ann / C_B for any price. The budget is β times the substation reactive demand (Section 6).
* PSO-HS results are labelled `PSOHS_TEMPLATE` until verified against [12].

## 12. Economic data and sources (checked October 2026)

| Item | Value used | Source | Status |
|---|---|---|---|
| Exchange rate | ₦1,566.49 per US$ | Rate adopted by NERC in the July 2025 MYTO supplementary orders (e.g. KEDCO, ORDER/NERC/2025/067) | Official |
| Energy cost of losses, E_c | ₦120.01/kWh = generation ₦109.4 + transmission, admin and TIF ₦10.61 | NERC, July 2025 Supplementary Order to MYTO-2024 for AEDC (ORDER/NERC/2025/059) | Official. Cost of energy delivered to the DisCo |
| Energy cost, upper case | ₦209.50/kWh | Band A allowed tariff, AEDC, July 2024 to July 2025 (same order) | Official. Value if the energy could be sold |
| Demand tariff, T_d | 0 | NERC abolished fixed charges from February 2016. MD1 and MD2 classes are billed per kWh only | Official policy. kVA reduction still reported |
| Capacitor cost, C_u | US$25/kVAr installed = ₦39,162/kVAr | Industry example of installed cost. NEPSI: capacitor units alone about US$2–10/kVAr, cost per kVAr is non-linear | Assumption. Replace with a Nigerian supplier quotation |
| Capacitor cost, low case | US$5/kVAr = ₦7,832/kVAr | Value used in the capacitor-placement literature | Sensitivity case |
| Hours per year at 50/100/125 % load | 2,000 / 5,260 / 1,500 h | Three-level durations of a widely cited capacitor-placement study (Clustering Based Optimization, Int. J. Electrical Power & Energy Systems, 2014). Its peak multiplier is 1.6, not 1.25 | Literature assumption. Replace with the feeder's load-duration data |
| Supply hours per day | 24 (benchmarks). Set `supply_hours_per_day` in a network's meta.csv | Band A feeders are defined by at least 20 h of supply per day | Per network |

Notes:
* Prices change with each MYTO supplementary order. Record the order number and date used in
  Chapter 3, and rerun `analyse_results` if you update them (no re-optimisation needed).
* `economics.csv` and `economics_summary.csv` report five scenarios: central prices, capacitor
  cost −20 % and +20 %, the low literature capacitor cost, and energy valued at the Band A tariff.

## 13. FIS input scaling and membership calibration

**Problem found.** On the IEEE 69-bus system, every compliant plan reduces loss by at most
about 8 %, so the loss input F1 = loss / base loss stays between 0.92 and 1.0 and the FIS
reads every plan as High or Very High loss. A diagnostic showed a second, larger cause: when
PSO tunes the membership functions in the same particle as the plan (`'joint'`), the swarm
lowers its own fitness by reshaping the FIS rather than by reducing loss.

**Fix 1: ideal-nadir scaling** (`cfg.fis.input_scaling = 'utopia'`). Following standard
multi-objective practice (O. Grodzevich and O. Romanko, "Normalization and other topics in
multi-objective optimization," Fields-MITACS Industrial Problem-Solving Workshop, Toronto,
2006), the FIS inputs become x = (F − F_ideal)/(1 − F_ideal). The ideal value F_ideal is found
by minimising each term alone, subject to all constraints, at each loading level
(`utopia_probe`). The base case is the nadir (x = 1).

**Fix 2: calibration before planning** (`cfg.fis.tuning = 'calibrate'`). PSO tunes the nine
interior peaks to maximise Pareto-dominance consistency on a fixed set of sample plans: if
plan A is no worse than plan B on loss, voltage and cost and better on at least one, the FIS
must score A strictly higher. Because the scored plans are fixed, the tuning cannot be gamed.
The tuned peaks are kept only if they beat the uniform partition on held-out plans; otherwise
the uniform partition is kept. The FIS is then frozen for Stage 1 and Stage 2. `'joint'`
remains available for the ablation comparison.

**Evidence (Octave, 3 seeds, full evaluation budget, indicative only):**

| Network | Variant | Mean loss | Compliant | Note |
|---|---|---|---|---|
| IEEE 69-bus | Joint tuning, base scaling (earlier design) | 217.5 kW | 2 of 3 | |
| IEEE 69-bus | Calibrated FIS, ideal-nadir scaling | 211.6 kW | 3 of 3 | consistency 0.943 → 1.000 on held-out plans |
| IEEE 69-bus | Standalone PSO | 210.9 kW | 3 of 3 | |
| IEEE 33-bus | Joint tuning, base scaling | 145.8 kW (140.9–153.6) | 3 of 3 | |
| IEEE 33-bus | Uniform FIS selected, ideal-nadir scaling | 142.6 kW (142.2–142.8) | 3 of 3 | 2,100–2,150 kVAr |
| IEEE 33-bus | Standalone PSO | 140.7 kW | 3 of 3 | 2,250–2,400 kVAr |

Outputs: `utopia_points.csv`, `fis_calibration.csv`, and the FIS inputs x1–x3 of every final
plan in `fitness_results.csv`.

## 14. Corrections of October 2026 and partial rerun

`rerun_affected(results_dir)` reruns only the parts affected by these fixes, reusing the saved
Stage 1 plans in `all_results.mat`, and keeps the previous tables in `previous_tables/`.

1. **Ideal point where the voltage band is unreachable (defect fixed).** `utopia_probe` now
   minimises over the feasible set; if no feasible plan exists at a level it uses the
   budget-only ideal, and if the ideal still lies at or above the nadir (F = 1) the input keeps
   base-case scaling. The rerun keeps saved ideal values where the band is reachable (they were
   used by Stage 1 and calibration) and replaces only the defective levels (125 % load on both
   benchmarks).
2. **Convergence indicators (defect fixed).** `conv_metrics` replaces `t_conv` with the last
   iteration at which the best solution changed, the first iteration from which the best stays
   within 1 % of its final fitness with its final feasibility status, and the first feasible
   iteration. All are computed from the saved histories.
3. **Stage 2 stop reasons.** `stage2_switch` records why switching stopped and the PQ trace
   (`stage2_runs.csv`, `stage2_stop_reasons.csv`).
4. **Paired comparison.** `stats_method_comparison_paired.csv`: seed-paired Wilcoxon signed-rank
   tests with Holm correction, win/tie/loss counts and matched-pairs rank-biserial correlation,
   reported beside the unpaired tests.

## 15. Next-step additions (October 2026, v9)

1. **Stronger ideal points.** `cfg.utopia.seeds = 1:20` and `cfg.utopia.refine = true`: every seed's
   best plan is refined by `local_refine`, a deterministic best-improvement search over one-step size
   changes and bank relocations. In tests it reached 204.03 kW on the IEEE 69-bus system (best main-run
   plan 204.62 kW, previous probe 207.42 kW) and 138.47 kW on the 33-bus system (best main-run plan
   138.56 kW). The estimate is still an upper bound; `utopia_check.csv` counts plans that beat it.
   Checkpoint files carry the suffix `_u2`, so FPSO runs and calibration are recomputed with the new
   ideal points. PSO and PSO-HS do not use the FIS; their reruns reproduce the earlier results.
2. **Joint-tuning comparison (RQ4).** `cfg.joint_comparison = true` adds 30 FPSO runs per network with
   the membership peaks in the particle (`FPSO_joint`). Outputs: `joint_comparison_paired.csv`
   (paired signed-rank tests, Holm-corrected), `joint_divergence.csv`, `joint_tuned_peaks.csv`.
   Read the divergence counts comparatively: a calibrated run can also improve its fitness without
   lowering loss, because the FIS trades loss against voltage and cost.
3. **Pareto comparison.** `pareto_summary.csv`, `pareto_front.csv`, `pareto_per_seed_FPSO_vs_PSO.csv`:
   pooled front of compliant plans in (installed kVAr, loss), plans on it per method, hypervolume for
   two reference points, and per-seed dominance counts. Descriptive only.

## 16. Benchmark mode (v10): like-for-like comparison with published plans

Published capacitor plans for the IEEE 33- and 69-bus systems leave some buses below
0.95 pu and use buses outside the FPSO candidate set, so their losses cannot be compared
directly with the thesis results. Benchmark mode re-runs the study on their footing.

**What it changes (only when `cfg.benchmark.on = true`):**
- lower voltage limit relaxed to `cfg.benchmark.Vmin` (0.90 pu);
- buses used by the published plans added to the candidate set
  (33-bus: 8, 15, 16, 18, 25, 26, 31, 32; 69-bus: 11, 18, 21, 22, 62), giving M = 18 and 24 (one of the added 69-bus buses is already a candidate);
- results written to `results_benchmark/`, run files tagged `_bm`;
- joint-tuning and weight-sensitivity runs skipped (not needed for the benchmark).
Compliance with the thesis band (`cfg.report_band`, 0.95-1.05 pu) is still reported
for every plan.

**How to run it:**
1. In `config_fpso.m`, set `cfg.benchmark.on = true`.
2. Run `run_fpso_study`. Output goes to `results_benchmark/`; your main results are untouched.
3. Run `benchmark_report`. It writes, into `results_benchmark/`:
   - `benchmark_methods.csv`: best and median FPSO and PSO plans per network;
   - `benchmark_published.csv`: the published plans (`src/published_plans.m`)
     evaluated in this power flow, with reported and recomputed losses.
4. Set `cfg.benchmark.on = false` again before any further main-study runs.

`benchmark_report('published')` evaluates only the published plans and works without
benchmark mode. `run_benchmark_test` is a reduced end-to-end check (a few minutes, not
for thesis results).

Note that with the relaxed limit the uncompensated networks are already feasible
(minimum voltages 0.913 and 0.910 pu), so the search reduces to loss minimisation
within the budget, as in the published papers.

**Data variant note.** Most published 33-bus results use a base case of 210.97 kW, which comes
from line 7-8 printed as 1.7114 + j1.2351 ohm instead of the Baran and Wu value
0.7114 + j0.2351 ohm used here (202.68 kW). Reported 33-bus losses are therefore about
5 kW above what the same plans give in this model; `benchmark_published.csv` reports both.
