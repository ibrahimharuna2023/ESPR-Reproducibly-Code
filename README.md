# Reproducing published capacitor-placement results on the IEEE 33- and 69-bus systems

Code and data for the paper:

> H.I. Adamu, E.C. Ashigwuike, Abdullahi Mohammed S. B., C. Ejimofoh, "Reproducing published capacitor-placement results on the IEEE 33- and 69-bus systems: data variants, capacitor models and voltage limits," submitted to *Electric Power Systems Research*, 2026.

Everything runs in MATLAB. The repository lets anyone check the paper's three main claims:

1. The 210.97 kW base case of the 33-bus system comes from one altered entry for line 7–8.
2. Each published plan gives the losses in Table 2 under the constant-kVAr and constant-susceptance capacitor models.
3. The 30-run benchmark in Table 3 can be rerun with the same seeds.

## Requirements

- MATLAB R2016b or later. No toolbox is needed.
- MATPOWER 7.1 or later (free, https://matpower.org). Download it, unzip it, and either run `install_matpower` once in MATLAB, or pass its folder to `run_all` as below.

## Reproduce everything

Open MATLAB in this folder and type:

```
run_all                      % if MATPOWER is already installed
run_all('C:\matpower8.1')    % or give the MATPOWER folder
run_all('C:\matpower8.1', true)   % skip the 10-20 minute Table 3 benchmark
```

`run_all` does four things and marks every published number OK or DIFFERS:

1. Runs the 41 unit tests of the study code (power flow against MATPOWER Newton–Raphson, statistics, constraint rules).
2. Reproduces Tables 1 and 2 with the study code (`code/reproduce_table2.m`).
3. Reproduces Tables 1 and 2 again from the CSV files alone, with an independent sweep that needs neither MATPOWER nor the study code (`verification/verify_from_csv.m`).
4. Reproduces Table 3: 30 runs each of standard PSO and PSO–harmony search, the loss-only search, the paired signed-rank test, and the count of plans dominated by a published plan (`code/reproduce_table3.m`).

Results are written to `code/results/`. Each script can also be run on its own.

## Contents

| Folder | What it holds |
|---|---|
| `run_all.m` | Single entry point (above) |
| `code/` | MATLAB study code (version 11), with `reproduce_table2.m` and `reproduce_table3.m`. See `code/README.md` |
| `data/` | Bus and line data for both systems, including the 33-bus variant as printed by Tahir et al. (2022). See `data/README.md` |
| `plans/` | `published_plans.csv`: the 13 published plans (study, method, system, data used, reported loss, capacitors as `bus:kVAr;bus:kVAr`) |
| `verification/` | `verify_from_csv.m`: independent check of Tables 1 and 2 from the CSV files |
| `results/` | Outputs behind Tables 1–3, and Figures 1–3 |

## Expected results

| Case (Table 1) | Loss (kW) | Lowest voltage (pu) |
|---|---:|---:|
| 33-bus, standard data | 202.68 | 0.9131 |
| 33-bus, line 7–8 = 1.7114 + j1.2351 Ω only | 211.00 | 0.9038 |
| 33-bus, line 7–8 = 1.7114 + j1.2531 Ω only | 211.01 | 0.9037 |
| 33-bus, Tahir et al. data as printed | 210.99 | 0.9038 |
| 69-bus, standard data | 224.99 | 0.9092 |

Tables 2 and 3 are listed in the paper. `run_all` checks them automatically.

## Data sources

The line and load data are the Baran and Wu (1989) systems, taken from the MATPOWER case files `case33bw` and `case69` (MATPOWER 8.1). MATPOWER's own licence does not cover its case files. The values come from the public sources cited in `data/README.md`.

## Licence

Code: MIT licence (see `LICENSE`). Data and plan list: CC BY 4.0.

## How to cite

Please cite the paper above. Each release of this repository also has a Zenodo DOI (see `CITATION.cff`).

## Contact

Haruna Ibrahim Adamu, Department of Electrical/Electronic Engineering, University of Abuja, Abuja, Nigeria. ibrahim.haruna2023@uniabuja.edu.ng
