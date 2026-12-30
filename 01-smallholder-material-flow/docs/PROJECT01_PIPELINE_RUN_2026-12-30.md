# Project 01 pipeline run — 2026-12-30

## Run summary

- **Command:** `Rscript -e 'source("01-smallholder-material-flow/scripts/00_run_pipeline.R")'`
- **R:** 4.5.2
- **Inputs:** 75 Wave 4 `.dta` files in `data/raw/lsms_wave4/`, plus the checked-in reference tables
- **Outcome:** full pipeline completed; 3,352 households; 25 MFA input variables; five MFA dimensions; 1,000/1,000 Monte Carlo iterations succeeded
- **R warnings:** 13, listed below
- **Additional pipeline message:** the crop mass-balance check is skipped because `mass_crops` has no crop-level `processing` field (P08)

The captured full console log is at `/private/tmp/project01-pipeline-warnings-2026-12-30.log` in the current workspace. This concise inventory is the durable review record.

## Warning inventory

| # | Script / callsite | Warning | Review meaning / follow-up |
|---:|---|---|---|
| 1 | [`clean/crops.R:45`](../scripts/clean/crops.R#L45) | Long- and short-season `ag2a_08` value labels conflict at value 3. | Check the codebook and both raw-file labels before combining. Confirm whether the codes have the same meaning. |
| 2 | [`clean/crops.R:45`](../scripts/clean/crops.R#L45) | Long- and short-season `ag2a_10` value labels conflict at values 1–4. | Check the codebook and both raw-file labels before combining. Confirm whether the codes have the same meaning. |
| 3 | [`clean/crops.R:104`](../scripts/clean/crops.R#L104) | `upData()` unit metadata names `frac_remain`, which is absent from the object. | Align or remove the stale metadata entry. |
| 4 | [`clean/animals.R:111`](../scripts/clean/animals.R#L111) | `data.table` reports a shallow copy before adding/removing a column in animal data. | Copy-efficiency notice; no pipeline failure reported. |
| 5 | [`clean/destinations.R:38`](../scripts/clean/destinations.R#L38) | `upData()` unit metadata names `value_sales`, which is absent from the object. | Align or remove the stale metadata entry. |
| 6 | [`impute/animals.R:154`](../scripts/impute/animals.R#L154) | `upData()` drop list names absent variables `bot`, `top`, and `topown`. | Align or remove the stale drop entries. |
| 7 | [`impute/animal_products.R:103`](../scripts/impute/animal_products.R#L103) | `upData()` drop list names absent variable `lf08_06`. | Align or remove the stale drop entry. |
| 8 | [`impute/animal_products.R:293`](../scripts/impute/animal_products.R#L293) | `upData()` label metadata names `need`, which is absent from the input object. | Review the metadata call; `need` is derived in the same call, so confirm whether the warning is expected and whether the label is retained. |
| 9 | [`impute/destinations.R:51`](../scripts/impute/destinations.R#L51) | `upData()` label metadata names `nplots`, which is absent from the input object. | Align the label with the current column name or remove the stale metadata entry. |
| 10 | [`impute/destinations.R:68`](../scripts/impute/destinations.R#L68) | `data.table` reports a shallow copy before adding/removing a column in merged crop data. | Copy-efficiency notice; no pipeline failure reported. |
| 11 | [`impute/destinations.R:96`](../scripts/impute/destinations.R#L96) → [`functions.R:168`](../scripts/functions.R#L168) | `clear.labels()` produces “NAs introduced by coercion to integer range.” | Identify the affected field and verify that stored values remain unchanged after label removal. |
| 12 | [`impute/destinations.R:102`](../scripts/impute/destinations.R#L102) → [`functions.R:168`](../scripts/functions.R#L168) | `clear.labels()` produces “NAs introduced by coercion to integer range.” | Identify the affected field and verify that stored values remain unchanged after label removal. |
| 13 | [`impute/destinations.R:139`](../scripts/impute/destinations.R#L139) | `data.table` reports a shallow copy before adding/removing a column in merged tree data. | Copy-efficiency notice; no pipeline failure reported. |

The value-label and labelled-class warnings need review before treating those fields as fully validated. The `upData()` warnings identify metadata entries that no longer match their objects. The shallow-copy notices concern data.table copying behavior and did not stop the run.
