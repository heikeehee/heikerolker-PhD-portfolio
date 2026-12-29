# Project 05 — Wave 5 Variable Audit

This project checks whether variable names from the Wave 4 raw survey files loaded by Project 01 also occur in the local Wave 5 raw files.

## Run

From the portfolio root, run:

```r
source("05-wave5-variable-audit/scripts/check_wave5_variables.R")
```

Run the command from the portfolio root. The audit reads Stata metadata and variable names; it does not transform or save survey records. Results are written to `05-wave5-variable-audit/outputs/`.

## Outputs

- `wave4_wave5_variable_labels.csv` — one row per variable across both waves, with file, variable name, variable label, and exact-name matches in the other wave. Filter `wave = Wave5`, then search or sort `variable_label` to look for renamed candidates. `other_wave_labels` shows the Wave 4 label for an exact-name match.
- `wave4_wave5_value_labels.csv` — one row per coded value label, showing the variable, stored value, and displayed category label (for example, coded response categories).
- `wave5_variable_coverage.csv` — each Wave 4 source variable, whether the same name appears anywhere in Wave 5, and the Wave 5 file or files where it appears.
- `wave5_source_summary.csv` — coverage totals by Wave 4 source file, including the likely Wave 5 counterpart.
- `wave5_file_candidates.csv` — the top Wave 5 file candidates for each Wave 4 source, ranked by shared variable names.
- `wave5_schema_inventory.csv` — variable counts for the Wave 5 files inspected.

The comparison is based on exact variable names. A matching name does not prove that the definition, unit, reference period, questionnaire meaning, or population is unchanged. The source-file list is the active Project 01 Wave 4 input set, so its variables are a superset of the fields currently used by cleaning and imputation scripts. Missing names should be reviewed against the specific scripts and Wave 5 codebook before deciding whether the analysis can be carried forward.

## Label lookup

To regenerate both label files after changing the local Stata data, run from the portfolio root:

```r
source("05-wave5-variable-audit/scripts/export_wave_labels.R")
```

The label export covers every `.dta` file found under both wave directories, not only the Project 01 input files. Open the CSVs in a spreadsheet and use filters. Search Wave 5 variable labels for concepts used in Wave 4; the exact-name columns help orient the comparison, while changed names require manual review. Similar labels are candidate clues, not confirmation of equivalent questions or units.
