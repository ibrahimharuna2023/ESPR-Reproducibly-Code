# Adding a network

Any network placed in this folder is found automatically when `cfg.networks = 'auto'`
(the default in `config_fpso.m`). Add networks at any time. On the next run of
`run_fpso_study`, completed runs of the other networks are reloaded from `results/` and
only the new network is computed.

## Option 1: CSV folder (recommended for field data such as the Nigerian feeder)

Create a sub-folder, for example `networks/nigeria_feeder/`, containing three files.
Copy them from `_TEMPLATE/`. All values are in physical units. The first row is a header.

**bus.csv**

| Column | Meaning |
|---|---|
| bus_id | Integer bus number, unique |
| type | 3 for the substation (slack) bus, 1 for every other bus. Exactly one bus has type 3 |
| P_kW | Active load at the bus, kW (0 if none) |
| Q_kVAr | Reactive load at the bus, kVAr (0 if none) |

**branch.csv**

| Column | Meaning |
|---|---|
| from_bus, to_bus | Bus numbers at each end |
| R_ohm, X_ohm | Series resistance and reactance, ohms |
| status | 1 in service, 0 open (optional, default 1) |

**meta.csv** (key,value rows)

| Key | Meaning |
|---|---|
| base_kV | Line-to-line base voltage, kV (required, for example 11 or 33) |
| base_MVA | Base power, MVA (required) |
| slack_V_pu | Substation voltage, pu (optional, default 1.0) |
| name, source, permission, collection_date | Documentation, carried into the results |

The loader checks that there is exactly one slack bus, that bus numbers are unique, that
every branch refers to known buses, that resistances are positive, and that the in-service
network is radial and connected. Any failure stops the run with a message naming the problem.

## Option 2: MATPOWER case file

Place a MATPOWER case file (for example `case_feeder.m`) in this folder. It must be radial,
with one slack bus (type 3).

## Notes

* Folders and files whose names start with `_` are ignored. `_TEMPLATE` holds empty files,
  and `_example_case33bw_csv` is the IEEE 33-bus system exported to the CSV format as a worked
  example. Copy it without the leading underscore to see it picked up.
* The folder or file name becomes the network name in all results. Use letters, digits and
  underscores.
* To run one network only, set `cfg.networks = {'networks/nigeria_feeder'}`.
