# Cooling Center Location and Scheduling Problems (CCLSPs)

This repository contains the OPL model and data files for the Cooling Center Location and Scheduling Problems (CCLSPs) described in:

> Sakamura, R., Tong, D., Hondula, D. M., & Solís, P. A Scorching Divide: Optimizing Cooling Center Locations and Scheduling to Improve Coverage for Heat-Vulnerable Populations. Manuscript under review at *Computers, Environment and Urban Systems*.

The citation will be updated upon publication.

The CCLSPs jointly determine cooling center locations and hourly operating schedules to maximize heat-risk-weighted coverage of vulnerable populations. The models are applied to individuals experiencing homelessness in the urbanized portion of Maricopa County, Arizona.

## Contents

| Model | Formulation | Scenario | Model file | Data file |
|---|---|---|---|---|
| Model 1 | CCLSP-FlexOH | A | `CCLSP_Model1_A_Flex.mod` | `CCLSP_Model1_A.dat` |
| Model 2 | CCLSP-FixOH | A | `CCLSP_Model2_A_Fix.mod` | `CCLSP_Model2_A.dat` |
| Model 3 | CCLSP-FixOH-NS | A | `CCLSP_Model3_A_FixNS.mod` | `CCLSP_Model3_A.dat` |
| Model 4 | CCLSP-FlexOH | B | `CCLSP_Model4_B_Flex.mod` | `CCLSP_Model4_B.dat` |
| Model 5 | CCLSP-FixOH | B | `CCLSP_Model5_B_Fix.mod` | `CCLSP_Model5_B.dat` |
| Model 6 | CCLSP-FixOH-NS | B | `CCLSP_Model6_B_FixNS.mod` | `CCLSP_Model6_B.dat` |

Excel data files:

- `ScenarioAdat_HMLtoCC_Shared.xlsx` (used by Models 1–3)
- `ScenarioBdat_HMLto250CC_Shared.xlsx` (used by Models 4–6)

Formulations:

- **FlexOH** (flexible operating hours): each site may have a different start time on each day.
- **FixOH** (fixed operating hours): each site keeps the same daily schedule on all of its operating days.
- **FixOH-NS** (fixed operating hours and no Sunday operations): as FixOH, but all selected sites operate Monday–Saturday and are closed on Sunday.

Scenarios:

- **Scenario A** optimizes the operating schedules of the 95 existing cooling centers.
- **Scenario B** jointly selects sites from 250 candidate sites and optimizes their operating schedules.

## Software

The models are written in OPL for IBM ILOG CPLEX Optimization Studio.

| Model | Platform | CPLEX version | Time limit |
|---|---|---|---|
| Model 1 | Desktop | 12.8 | None (solved to optimality) |
| Model 2 | HPC cluster | 22.1.1 | 14 hours (50,400 s) |
| Model 3 | Desktop | 12.8 | None (solved to optimality) |
| Model 4 | Desktop | 12.8 | 48 hours (172,800 s) |
| Model 5 | HPC cluster | 22.1.1 | 24 hours (86,400 s) |
| Model 6 | Desktop | 12.8 | None (solved to optimality) |

All models use default CPLEX settings, except for the time limits, which are set in the `execute` block of Models 2, 4, and 5 (`cplex.tilim`). Hardware details are given in the paper.

The data files read input from Excel through `SheetConnection` and `SheetRead`. `SheetRead` is not supported on every platform (it was unavailable on the HPC cluster used for Models 2 and 5); see Notes for an alternative.

## Data

### Shared data

Each shared Excel file contains one sheet:

- **`911Calls_0-23`**: temporal heat-risk weights *q_t* for hours 0–23 in cells B2:B25 (24 values). The weights are each hour's share of heat-related 911 calls recorded by the City of Phoenix Fire Department in 2025 and sum to one.

### Withheld data

The locations of individuals experiencing homelessness come from the 2025 Point-in-Time (PIT) count. These data contain confidential individual locations and cannot be redistributed under our data use agreement with the Maricopa Association of Governments (MAG). Researchers can request access to the PIT data directly from MAG.

For the same reason, the distance sheets have been removed from the shared Excel files, because distances to known sites could be used to infer individual locations. To run the models, add the following sheet(s) to the Excel file, or point `SheetConnection` in the data file to your own file.

| Scenario | Sheet(s) | Range read by the data file | Rows |
|---|---|---|---|
| A | `Distance` | `A2:C358436` | 358,435 (3,773 demand points × 95 sites) |
| B | `Distance` and `Distance2` | `A2:C471751` and `A2:C471501` | 471,750 + 471,500 = 943,250 (3,773 × 250) |

Each row contains one demand point–candidate site pair, with three columns:

| Column | Name | Description |
|---|---|---|
| A | `HID` | Demand point ID (1..M) |
| B | `CID` | Candidate site ID (1..N) |
| C | `dist` | Straight-line distance between the demand point and the site (miles) |

The header row (row 1) is not read. In Scenario B, the pairs are split across two sheets and combined in the model (`L1` and `L2`). Every demand point–site pair must appear exactly once. In the paper, distances were calculated in ArcGIS Pro.

To use a different number of demand points or candidate sites, update `M` and `N` in the data file and the cell ranges in the `SheetRead` statements.

## Parameters

| Parameter | Description | Value in the case study |
|---|---|---|
| `N` | Number of candidate sites | 95 (Scenario A); 250 (Scenario B) |
| `M` | Number of demand points | 3,773 |
| `D` | Number of days in the planning period | 7; 6 for Models 3 and 6 (Monday–Saturday) |
| `T` | Last hour index of a day | 23 (see the note below) |
| `R` | Daily operating duration (hours) | 8 |
| `U` | Maximum number of operating days per site | 6 (Models 1, 2, 4, 5) |
| `QW` | Total operating hours of the current system over the week | 4,991.5 (Models 1–3) |
| `P` | Number of sites to be selected (*p*) | 85, 95, or 105 (Models 4–6) |
| `maxdist_w` | Coverage distance threshold (miles) | 0.75; 0.25 and 0.5 in the sensitivity analysis (Model 6) |
| `q` | Temporal heat-risk weights | From the `911Calls_0-23` sheet |

**Hour indexing:** hours are indexed 0..T in the code, so `T = 23` corresponds to *T* = 24 hours per day in the paper. Start times range over 0..T−R+1 (0–16), so that every operating block ends by hour 23.

**Variable names:** decision variables follow the paper's notation with the suffix `_w` (walking access): `xw` = *x*, `yw` = *y*, `uw` = *u*, `zw` = *z*, `ww` = *w*, and `piw` = *π*. Each constraint is labeled with its equation number in the paper.

## Running the models

1. Create a project in IBM ILOG CPLEX Optimization Studio and add a model file and its data file to a run configuration.
2. Place the Excel data file (with the distance sheets added) in the project folder, or update the path in `SheetConnection`.
3. Run the configuration.

To reproduce the Scenario B results for each network size, set `P` to 85, 95, or 105 in the data file and run the model once for each value. To reproduce the distance-threshold sensitivity analysis, set `maxdist_w` to 0.25 or 0.5 in `CCLSP_Model6_B.dat`.

Models 2, 4, and 5 stop at their time limits. Because the search path of CPLEX can depend on the version, hardware, and number of threads, rerunning these models may produce incumbents and optimality gaps that differ slightly from those reported in the paper.

## Output files

Each model writes three CSV files to the project folder. Each run overwrites the files from the previous run, so rename them before running the model with a different `P` or `maxdist_w`.

| File | Contents |
|---|---|
| `Scenario[A/B]_[Flex/Fix/FixNS]_SelectedCC.csv` | Operating schedule of each site. Models 1 and 4: hourly operation on each day (columns `day-hour`, e.g., `1-0` … `7-23`). Models 2, 3, 5, and 6: daily schedule (columns `0` … `23`). The last column, `Selected`, is 1 if the site operates at least once. |
| `Scenario[A/B]_[Flex/Fix/FixNS]_CoveredHML.csv` | Hourly coverage of each demand point (columns `day-hour`). The last column, `Covered`, is 1 if the demand point is covered at least once in the planning period. |
| `Scenario[A/B]_[Flex/Fix/FixNS]_WeeklySchedule.csv` | Models 1, 2, 4, and 5: operating days of each site (columns `Mon` … `Sun`). Models 3 and 6: hourly operation of each site on each day (columns `day-hour`, Monday–Saturday), with a `Selected` column. |

Day 1 is Monday. Model 5 also prints the number of demand points covered at least once to the OPL console.

Because the `CoveredHML` files contain individual-level coverage, outputs generated from the PIT data should not be shared.

## Notes

- **Data input on the HPC cluster:** `SheetRead` was not available on the HPC cluster, so for Models 2 and 5 the data read from Excel were instead listed directly in the data files using OPL syntax. The values are identical to those in the Excel files:

  ```
  q = [0.00698324, 0.004655493, ..., 0.009310987];   // 24 weights, hours 0-23
  L1 = { <1,1,0.50>, <1,2,1.20>, ... };               // <HID, CID, dist> (illustrative values)
  ```

  Model 2 uses `L` instead of `L1` and `L2`. The shared data files use `SheetRead`; to run the models where `SheetRead` is not supported, replace the `SheetRead` statements with lists in this format.
- **Model 5** includes one constraint that is not part of the formulation in the paper: a site has a daily schedule (`uw`) only if it is selected (`piw`). It does not change the optimal objective value, but it ensures that the output schedule includes only selected sites.
- **Model 6:** the upper index of the start-time constraint (Constraint 17) was changed from `0..T-R` to `0..T-R+1` after the reported runs, for consistency with the other models and the paper. [Confirm after rerun: The change does not affect the results; rerunning the model gives the same objective value.]

## License

The code in this repository is released under the MIT License. See `LICENSE` for details.

## Citation

If you use these models, please cite the paper listed at the top of this file.

## Contact

- Daoqin Tong (corresponding author): 
- Ryu Sakamura (code): 
