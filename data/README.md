# Data

All impedances are in ohms and all loads in kW and kVAr. Both feeders are 12.66 kV. Bus 1 is the substation (type 3).

| File | Contents |
|---|---|
| `ieee33_bus_standard.csv` | 33-bus loads (total 3715 kW, 2300 kVAr) |
| `ieee33_line_standard.csv` | 33-bus lines as published by Baran and Wu. The last five rows (status 0) are the normally open tie switches. They are not used in the radial power flow |
| `ieee33_line_variant_tahir.csv` | The 33-bus line data as printed by Tahir et al. (2022). It differs from the standard data in three entries (see below) |
| `ieee69_bus_standard.csv` | 69-bus loads |
| `ieee69_line_standard.csv` | 69-bus lines |

## The 33-bus variant

| Line | Standard (Ω) | Tahir et al. (Ω) |
|---|---|---|
| 1–2 | 0.0922 + j0.0470 | 0.0922 + j0.0477 |
| 7–8 | 0.7114 + j0.2351 | 1.7114 + j1.2351 |
| 9–10 | 1.0440 + j0.7400 | 1.0400 + j0.7400 |

The line 7–8 entry alone raises the base-case loss from 202.68 kW to 211.00 kW. The other two entries change it by about 0.01 kW.

## Sources

- M.E. Baran, F.F. Wu, Network reconfiguration in distribution systems for loss reduction and load balancing, IEEE Trans. Power Deliv. 4 (1989) 1401–1407. https://doi.org/10.1109/61.25627 (33-bus system)
- M.E. Baran, F.F. Wu, Optimal capacitor placement on radial distribution systems, IEEE Trans. Power Deliv. 4 (1989) 725–734. https://doi.org/10.1109/61.19265 (69-bus system)
- R.D. Zimmerman, C.E. Murillo-Sánchez, R.J. Thomas, MATPOWER: steady-state operations, planning, and analysis tools for power systems research and education, IEEE Trans. Power Syst. 26 (2011) 12–19. Case files `case33bw.m` and `case69.m`, MATPOWER 8.1.
- M.J. Tahir, M.B. Rasheed, M.K. Rahmat, Optimal placement of capacitors in radial distribution grids via enhanced modified particle swarm optimization, Energies 15 (2022) 2452. https://doi.org/10.3390/en15072452 (variant line data)
