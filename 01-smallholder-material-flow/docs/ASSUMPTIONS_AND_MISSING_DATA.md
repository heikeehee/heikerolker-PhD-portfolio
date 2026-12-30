# Project 01 assumptions and missing-data register

This is the working register for analytical assumptions and missing-value decisions in Project 01. Use it to decide what the pipeline should do. After a decision is made, update the script and add the register ID beside the implemented rule. Keep affected-record counts out of this file until a pipeline run produces them.

## Authoritative review queue

This is the single active work list for Project 01. The detailed tables below define the assumptions and evidence behind each item; this queue sets the current priority and status. Historical `backlog.md`, `FLAGS_REVIEW.md`, and session notes are context only. Do not maintain a second status list in those files.

| Queue ID | Priority | Open work | Linked register / legacy IDs | Status |
|---|---|---|---|---|
| Q01 | High | Capture and inspect the R warnings from a full run; retain the run log and refreshed diagnostics for conversions, animal matches, yield-gap matches, egg allocation, exclusions, household joins, and MFA. | M01–M07, P08; B09; E_roster_dup, E_roster_nomatch | Complete; warning follow-ups are in Q02 and Q10 |
| Q02 | High | Profile missingness and `na.rm = TRUE` effects field by field; confirm structural-zero gateways and participation flags against survey definitions. Review the conflicting season-file value labels and the two labelled-class coercion warnings. | S01–S05; B02; E01, E04, E08; E_sz_*; run-note warnings 1–2 and 11–12 | Open |
| Q03 | High | Review exclusions and reporting alignment: crop/destination anti-joins, area fallback, milk plausibility thresholds, residue response, and mass-balance threshold; document counts and codebook evidence. | E02, E03, E05–E10; P03; EX01; E_crops_no_dest, E_dest_no_crops; B09 | Open |
| Q04 | High | Compare excluded and included households, then run a labelled imputation sensitivity through MFA and report whether factor scores or conclusions change; carry the limitation into Projects 02 and 03. | B01; P1-01 | Open |
| Q05 | High | Treat production minus sales as the pool requiring allocation. Estimate consumption from the household recall cross-reference; define the remaining pool as unallocated, then derive a range across recall, household-size, production-period, and other allocation assumptions. Investigate sales exceeding production as a period/stock/accounting discrepancy. | M05; historical A17 | Open |
| Q06 | Medium | Resolve unmatched recall/product conversion factors, unsupported animal feed fractions, and missing yield-gap mappings; profile affected records before selecting mappings or exclusions. | M01–M04; A01, A06 | Open |
| Q07 | Medium | Review animal-product and feed assumptions with possible substantive effects, including edible-weight/offal overlap, tethering definition, egg/feed factors, and milk/feed factors. Keep the mixed feed-unit limitation visible in reporting. | A10–A16, A21, A29–A36; U03–U05; B08 | Open; B08 is a documented data limitation |
| Q08 | Medium | Test processed-crop extraction rates and nonzero processing loss; verify the survey input unit and document unsupported-rate fallbacks and anti-double-counting rules. | A07–A09, A24–A28; PC01–PC14; U03; B05 | Open |
| Q09 | Medium | Confirm reference coverage and classification, then review MFA specification, missing-value handling, survey weights, and uncertainty ranges against the thesis analysis. | R01–R02; EX02; A37–A45; P01–P06; B04, B06 | Open |
| Q10 | Low | Reconcile remaining source/correction assumptions and publication details; validate Sankey processing allocations, clean stale `upData()` metadata entries, and update README claims/output links to match artifacts actually delivered. | A02–A05, A08, A12–A13, A17–A20, A22–A23; P07, P09; U01–U02; B03; run-note warnings 3, 5–9 | Open |
| Q11 | Deferred | Consider a shared cross-project item-group reference only after Projects 01–03 stabilize. | B07 | Deferred |

Queue IDs are stable references for the work, while the M/S/A/P IDs below identify individual analytical decisions. Mark a queue item complete only when its evidence, code change (if needed), and refreshed diagnostic are recorded here.

## How to work through the register

1. Review the **Open missing-value decisions** first. These cases determine whether a missing value should stay missing, be derived, be set to zero, or cause a record to be excluded.
2. Then review assumptions that already produce a value. A value can be available and still depend on a provisional or weakly supported rule.
3. For each row, record the decision and rationale here before changing the code. Update the script in the same change and add the register ID beside the implemented rule.
4. Use these statuses consistently: **Open** means no decision; **Provisional** means code applies a rule that still needs justification or sensitivity analysis; **Decided** means the rationale and evidence are recorded; **Retired** means the rule is no longer used.

The tiers describe the evidence used by a transformation:

- **Tier 1 — survey-backed completion:** skip patterns, related reported values, or documented record corrections.
- **Tier 2 — reference-based estimation:** literature or reference-table factors used to derive values not supplied by the survey.
- **Tier 3 — external/model estimate:** external potential values or statistical/model-based estimates.

## Code lookup by register ID

- A01: `scripts/impute/recall.R`
- A02–A05: `scripts/impute/crops.R`
- A06–A09: `scripts/impute/ag_produce.R`
- A10–A11, A32–A36: `scripts/impute/animals.R`
- A12–A16, A31: `scripts/impute/animal_products.R`
- A17–A21, A29–A30: `scripts/impute/milk.R`
- A22–A23: `scripts/impute/destinations.R`
- A24–A28: `scripts/impute/processed_crops.R`
- A37–A40: `scripts/impute/yield_gap.R`
- A45: `scripts/impute/yield_gap.R`
- A41–A42, P01–P03: `scripts/06_mfa_input.R` and `scripts/07_mfa_analysis.R`
- A43–A44, P04: `scripts/08_uncertainty.R`
- M06–M07, S04–S05: `scripts/04_build_households.R`
- M08: `scripts/07_mfa_analysis.R`

Missingness is a separate classification. For each affected field, distinguish structural zero, skipped response, unknown/unreported value, invalid value, unmatched reference, and not applicable. Do not treat an unmatched reference or an unreported quantity as a structural zero without evidence.

## Open missing-value decisions

| ID | Field / situation | Current code behavior | Tier | Status | Decision to make | Action |
|---|---|---|---|---|---| --- |
| M01 | Recall item/unit has no conversion factor | Converted quantity remains `NA`; the script prints unmatched consumed item/unit combinations and writes a diagnostic CSV. | 2 | Open | Add a defensible factor, use a documented broader category, exclude the quantity, or retain `NA`. Profile unmatched items and quantities after a data run. See `scripts/impute/recall.R`. | Run script, check csv and complete. |
| M02 | Processed agricultural product has no litre-to-kg factor | `conv` is `NA`, so converted production/input/sales quantities can remain `NA`. Several table entries are intentionally missing. | 2 | Open | Fill only with a traceable source; otherwise retain `NA` and decide how affected records enter downstream totals. Profile each crop/product/unit combination. See `scripts/impute/ag_produce.R`. | Run script, check csv and complete. |
| M03 | Livestock type has no matching feed-practice fraction | Feed and grazing estimates remain `NA`; the script prints unmatched animal types. | 2 | Open | Choose a justified surrogate by animal type or keep `NA` and exclude only from feed estimates. Do not replace these with zero by default. See `scripts/impute/animals.R`. |
| M04 | Crop has no GYGA potential-yield match | Yield gap remains `NA`; unmatched crop IDs are printed. | 3 | Open | Add a documented mapping/reference value, use regional data, or exclude that crop from yield-gap summaries. See `scripts/impute/yield_gap.R`. |
| M05 | Egg consumption allocation | `impute/animal_products.R` applies the supplied historical recall rule: household weekly recall is scaled to the egg-production period; if it does not fit the production-minus-sales pool, the mean per-person weekly recall among egg-producing consumers is scaled to that period. The remainder after estimated consumption is unallocated. Where sales exceed measured production, the current historical rule can return a negative value from the accounting residual. | 1 | Provisional | Validate the port and the time/unit basis of production and sales; investigate `sold > produced` as an accounting-period or stock-flow discrepancy, not automatically as invalid survey data. Then derive a range across internal recall/production assumptions and retain the remaining balance as unallocated. Keep missing household size or non-positive production duration visible in diagnostics. See `scripts/impute/animal_products.R`. |
| M06 | Household owns cattle but household milk total is `NA` | The household builder preserves `NA`; it does not infer milk production for an owner. MFA later applies column-mean imputation to numeric `NA`s. | 1/analysis | Open | Decide whether to impute at household level, exclude from the MFA fit, or retain `NA` and use a missing-data method. See `scripts/04_build_households.R` and `scripts/07_mfa_analysis.R`. |
| M07 | Household owns poultry but egg production is `NA` | The household builder preserves `NA`; MFA later applies column-mean imputation. | 1/analysis | Open | Decide whether to infer production, exclude from the MFA fit, or retain `NA` and use a missing-data method. Egg consumption allocation (M05) is a related but distinct issue. |
| M08 | Missing values entering MFA | `07_mfa_analysis.R` replaces numeric `NA`s with their column mean before MFA; the code itself flags this as a bias-prone fallback. | Analysis | Open | Decide whether mean imputation is acceptable, use `missMDA::imputeMFA()`, or define another complete-case/sensitivity approach. Document the population and variables affected. |

### Missingness rules already applied but still needing confirmation

| ID | Situation | Current behavior | Status | Review question |
|---|---|---|---|---|
| S01 | Crop harvest gateway says no | Harvest-related quantities are set to zero. | Provisional | Confirm the gateway semantics and check that “no” is a true structural zero in all affected records. |
| S02 | Livestock ownership/transaction gateway says no | Selected livestock quantities are set to zero. | Provisional | Confirm each gateway/quantity pairing against the codebook; retain unknown responses as missing. |
| S03 | Crop/tree disposition gateway says no | Selected sold, stored, and loss quantities are set to zero. | Provisional | Confirm the rules by gateway and variable, including whether loss percentage is skipped when `lost == no`. |
| S04 | Household participation flag says no | Household-level structural-zero guards set selected totals to zero; households with participation but missing quantity remain `NA`. | Provisional | Confirm participation flags are complete and aligned with the survey universe. |
| S05 | Household aggregation uses `na.rm = TRUE` | Missing components can be omitted from sums, making partial totals look complete. | Open | Decide field by field whether missing components are structural zero, incomplete total, or acceptable partial sum. See `scripts/04_build_households.R`. |

## Assumptions that currently produce estimates

These are not all missing-value imputation decisions, but they determine values used downstream. **Provisional** entries should be closed or explicitly accepted before final results.

| ID | Rule / parameter | Current implementation | Tier | Status / next step |
|---|---|---|---|---|
| A01 | Recall unit conversion factors | Item/unit-specific reference factors convert reported quantities to kg; unmatched combinations follow M01. | 2 | Provisional — document/verify sources and review M01 cases. |
| A02 | Zero GPS area | GPS area of zero is treated as invalid (`NA`). | 1 | Provisional — retain the recorded LSMS guidance/source; assess whether any valid zero-area plots exist. |
| A03 | Composite plot area | Prefer GPS area where valid; fall back to farmer-reported area. | 1 | Provisional — retain the rationale and check availability/mismatch patterns. |
| A04 | Alternative harvested area | Scales farmer-estimated harvested area by the GPS/farmer area ratio. | 1 | Provisional — review mismatch records and define behavior for zero/missing farmer area. |
| A05 | Total crop harvest | `harvest_remain + quant_harvest`; assumes remaining crop will be collected. | 1 | Provisional — compare with reported harvest only as a sensitivity case. |
| A06 | Processed-product density factors | Product-specific litre-to-kg factors; some entries are missing. | 2 | Open where factor missing (M02); verify all populated values and sources. |
| A07 | Processed-product input allocation | Heuristic cascade uses counts and input/output ratios to allocate input across products/by-products. | 1 | Provisional — inspect unresolved/ambiguous cases and document the intended mass-balance rule. |
| A08 | Household 3208-001 processed input | Input is divided by two as a record-specific correction. | 1 | Provisional — verify against source data and keep the correction auditable. |
| A09 | Unresolved processed input fallback | Remaining missing allocation is set to the full input quantity. | 1 | Provisional — profile affected records; consider retaining `NA` or flagging the allocation instead. |
| A10 | Carcass component fractions | Reference breakdown factors estimate meat, offal, hides, inedible weight, edible weight, and feed requirement. | 2 | Provisional — confirm whether edible weight includes offal to avoid double counting; assess factor uncertainty. |
| A11 | Tethering/feed practice | When secondary practice exists, it replaces “tethering”; unmatched practice remains subject to M03. | 1 | Provisional — confirm codebook meaning and whether feed2 is an appropriate substitute. |
| A12 | Hides allocation | A heuristic allocates household hides across animal types using slaughter information. | 1 | Provisional — review branch logic and affected records. |
| A13 | Manual hides splits | Three households have explicit animal-type allocation values (7294-001, 8014-001, 4764-001). | 1 | Provisional — verify each against source records and retain a correction note. |
| A14 | Poultry feed fractions | FAO/SSA backyard poultry fractions are applied across poultry categories. | 2 | Provisional — document scope and test sensitivity if these feed estimates materially affect results. |
| A15 | Egg laying rate | 45 eggs/hen/year is used to estimate required poultry numbers. | 2 | Provisional — compare with the recorded 30/60 low/high sensitivity values. |
| A16 | Egg feed conversion ratio | Egg production uses 2.3 kg DM feed per kg eggs. | 2 | Provisional — compare with the documented 1.8/3.0 alternatives. |
| A17 | Milk average completion | Three household averages are derived from related reported values: 1001-001 from low; 1002-001 midpoint; 2943-001 disposition sum. | 1 | Provisional — verify source records and preserve flags showing these are derived values. |
| A18 | Milk processing correction | If processed milk is below processed milk sold, processed is raised to the sold amount; remaining missing processed values become zero. | 1 | Provisional — confirm skip semantics and whether the zero fallback is warranted. |
| A19 | Milk uncertainty SD | SD is approximated as `(corrected_max - corrected_min) / 4`. | 2 | Provisional — compare with a distribution suited to asymmetric ranges. |
| A20 | Representative milk average | Weighted estimate uses 0.2 × min + 0.6 × average + 0.2 × max, with special handling when reported average equals dispositions. | 1/2 | Provisional — preserve the empirical rationale and compare with simple-average alternatives. |
| A21 | Milk feed fractions and FCR | Feed shares use literature values; milk feed need uses 0.7 kg DM per kg milk for both ruminant groups. | 2 | Provisional — review shared fractions and possible species-specific FCRs. |
| A22 | Household 8659-001 maize consumption | Consumption is corrected to 480 as a record-specific fix. | 1 | Provisional — verify against raw records and retain an auditable correction. |
| A23 | Crop residue estimate | FAOSTAT residue-to-product and dry-matter factors estimate residue flows; country-level values are used. | 2 | Provisional — assess crop matches and retain the ±20% RPR sensitivity. |
| A24 | Processing extraction rates | Crop-specific literature rates split processing input into product and by-product. | 2 | Provisional — review source coverage in Q08 and the rate table in `scripts/impute/processed_crops.R`. |
| A25 | No extraction-rate match | Crops absent from the table are treated as 100% product, with zero by-product. | 2 | Provisional — identify affected crops and decide whether this fallback is defensible. |
| A26 | Processing input field | Survey `input` is treated as volume sent to processing. | 1 | Provisional — survey has no transit-loss measure; document the limitation. |
| A27 | Processing mass balance | Product plus by-product equals input; processing waste is zero. | 2 | Provisional — assess a waste sensitivity case. |
| A28 | Processed sales accounting | Processed crop flows are decomposed from totals to avoid double counting. | 1/2 | Provisional — verify against survey questionnaire semantics. |
| A29 | Milk density | Milk litre-to-kg conversion uses 1.03 kg/L. | 2 | Provisional — reconcile the code, uncertainty range, and backlog B03 source check. |
| A30 | Milk period length | Milk quantities are annualized using 30.437 days per month. | 2 | Provisional — confirm this standard month approximation is appropriate for the survey reference period. |
| A31 | Egg unit conversion | Egg pieces use 41.26 g per egg; litre quantities use 1.03 kg/L. | 2 | Provisional — verify the egg-weight source/population and the density conversion. |
| A32 | Feed fractions for pig, poultry, and small ruminants | Literature fractions are applied to survey feeding-practice categories; backyard pig factors are used, poultry categories share factors, and small-ruminant categories share factors. | 2 | Provisional — confirm applicability by species and production system; retain NA for unsupported types (M03). |
| A33 | Dairy and beef feed conversion | The same feed conversion ratio is applied to dairy and beef cattle. | 2 | Provisional — verify against source definitions or test differentiated factors. |
| A34 | Nonstandard animal feed | Fish, honey, and other nonstandard livestock are omitted from feed estimation for lack of reference data. | 2 | Provisional — document exclusions and keep the affected types visible in diagnostics. |
| A35 | Animals lost to disease/injury | Feed requirement is not calculated for animals lost to disease/injury; only qualifying slaughter records enter that estimate. | 1/2 | Provisional — confirm that omitting these animals matches the target feed quantity. |
| A36 | Slaughtered animals presumed consumed | Slaughter count minus animals sold is treated as household-consumed slaughter; estimated consumed weight follows from that residual. | 1 | Provisional — confirm there is no other disposition for slaughtered animals and sold count aligns. |
| A37 | Crop-to-GYGA mapping | Rainfed millet is mapped to GYGA millet/finger millet; bulrush millet is not separately represented. | 3 | Provisional — retain mapping rationale or use a more suitable reference if found. |
| A38 | Missing irrigation classification | Plots without irrigation status are treated as rainfed in the yield-gap match. | 3 | Provisional — confirm that missing status means rainfed rather than unknown. |
| A39 | Negative yield gaps | Observed yields above GYGA potential are retained as negative gaps and flagged, not truncated or dropped. | 3 | Provisional — profile records and decide whether to retain, investigate, or sensitivity-test them. |
| A40 | Yield-gap scope | Country-level GYGA potential yields are used, regional variation and survey weights are not applied. | 3 | Provisional — document limits; consider regional/weighted estimates as sensitivity analysis. |
| A45 | Irrigated/rainfed match | Only plots explicitly marked irrigated are matched to irrigated GYGA yields; other/missing statuses use the rainfed match. | 3 | Provisional — confirm that missing irrigation status should be grouped with rainfed (also see S04). |
| A41 | MFA all-zero rows and transformations | All-zero rows are retained; `log(x + 1)` is used for zero-containing variables; five dimensions and seven variable groups are used. | Analysis | Provisional — review row influence, transformation sensitivity, and grouping/dimension rationale. |
| A42 | MFA inputs and mass-balance accounting | Crop seasons/types are collapsed by sum; selected products/by-products enter the MFA; residuals and some variables are excluded from the input matrix. | Analysis | Provisional — verify accounting definitions and match exclusions to the intended thesis model. |
| A43 | Uncertainty bounds | Monte Carlo uses 1,000 draws; loss multiplier is 0.5–1.5×; egg rate 30–60/year; milk FCR 0.6–0.8; residue RPR ±20%. | Analysis | Provisional — justify each range and increase draw count if precision is insufficient. |
| A44 | Uncertainty interpretation of residuals | Upper estimate assumes produced + missing; lower estimate assumes produced − unallocated. | Analysis | Provisional — verify the directional assumptions before interpreting uncertainty intervals. |

## Other analysis-stage decisions

These affect the analysis but are not record-level imputations. Keep them here so the register covers the assumptions that can change final results.

| ID | Decision | Current behavior | Status / next step |
|---|---|---|---|
| P01 | MFA dimension count | Five dimensions are retained. | Provisional — justify with the scree plot and variance retained. |
| P02 | MFA variable groups | Variables are assigned to seven groups. | Provisional — compare with the thesis grouping. |
| P03 | Exclusion/mass-balance thresholds | Disposition checks include ±30%; MFA input has a 10% mass-balance threshold. | Provisional — report sensitivity to thresholds. |
| P04 | Monte Carlo size and ranges | 1,000 draws; uncertainty ranges include milk density, loss rate, egg rate, and RPR. | Provisional — review precision and evidence for each range. |
| P05 | Unclassified items | Items lacking an MFA group may be excluded. | Open — identify which appear in analysis data, then classify or document exclusions. |
| P06 | Survey weighting | Canonical weighting approach is not selected. | Open — reconcile archived weighting scripts before final estimates. |
| P07 | Sankey and factor-map presentation | Primary factor map uses dimensions 1×2; Sankey categories are collapsed to crops/trees in places. | Provisional — review after scree plot and confirm required portfolio/thesis detail. |
| P08 | Crop mass-balance check and processing | `06_mfa_input.R` skips its crop balance check because `mass_crops` has no `processing` column. | Open — decide whether to join a crop-level processing input or report a balance check that excludes the processing node. |
| P09 | Sankey processed-product allocation | `09_outputs.R` assigns all extracted product to `prodsold`, sets `prodconsumed = 0`, and routes all by-product to the waste node. | Provisional — cross-reference `mass_agprod.rds` and the source survey fields; label the Sankey allocation as an assumption until product destinations are supported. |

## Record counts and diagnostics

Completed pipeline run: **2026-12-30**, R **4.5.2**, using the 75 `.dta` files in `data/raw/lsms_wave4/` and the checked-in reference tables. The full pipeline completed and regenerated the household, MFA, uncertainty, table, and figure outputs. The 13 R warnings are captured and classified in [`PROJECT01_PIPELINE_RUN_2026-12-30.md`](PROJECT01_PIPELINE_RUN_2026-12-30.md); the printed P08 mass-balance message is recorded there separately.

| Check | 2026-12-24 recorded baseline | 2026-12-30 completed run | Comparison / next action |
|---|---|---|---|
| Household sample | 3,352 | 3,352; 0 dropped from the 3,352-household spine | Same headline sample size. |
| MFA input | 25 variables | 3,352 × 25 | Same headline input shape. |
| MFA dimensions | 5 | 5; variance explained: 15.2%, 12.3%, 10.6%, 8.5%, 7.7% (54.3% cumulative) | Same dimension count. The old record does not preserve variance values for direct comparison. |
| Monte Carlo | 1,000/1,000 succeeded | 1,000/1,000 succeeded | Same iteration success count. Historical factor-score draws are not preserved for interval-by-interval comparison. |
| M01 recall conversions | 6 consumed item/unit combinations, 1 record each | 1 nonzero consumed record with an unmapped unit; 7 nonzero consumed records have a missing source unit | Different diagnostic definitions/output; review the seven missing-unit records and the one unmapped unit before deciding whether any can be converted. |
| M02 processed-product numeric outputs | No missing numeric values in `mass_agprod.rds` | 0 numeric missing values across 2,439 rows | Same result for this run; missing conversion-table entries still need use-by-record review. |
| M03 animal feed fractions | 15 unmatched animal-type records | 15 unmatched records | Same counts; keep unsupported types visible and do not default to zero. |
| M04 yield-gap coverage | 9,867 rows with missing potential yield across 37 crop IDs | 9,867 missing potential yields across 37 crop IDs; 9,868 missing yield-gap values; 11 negative yield gaps | Reference gap count is unchanged; negative yield gaps remain a separate review item. |
| M05 egg consumption | All 1,363 records reported as `consumed = 0` | 1,363 records: 150 recall-extrapolated, 344 mean-imputed, 528 assigned the remaining balance under the historical rule, 3 zero/boundary, 338 not allocated | The new code materially changes this result. Seven records have sales above measured production, yielding a negative accounting residual under the historical fallback. Review their period and stock-flow basis in Q05; do not interpret the negative values as negative household consumption or automatically discard the survey records. The old record contains no saved row-level results for direct comparison. |
| M06–M07 household guards | 0 households with ownership and missing milk/egg totals | 0 households for either guard | Same count. |
| Processing fallback | 119 rows treated as 100% product for seven crops | Same 119 rows and seven crops | Same; extraction-rate sensitivity and processing-loss assumptions remain open. |
| Crop/destination alignment | Not recorded | 45 crop records without a destination match; 6 destination records without a crop match | Profile these records and add interpretation to the methods notes. |
| Reference grouping | ~59 unclassified items in backlog; current run not recorded | 59 items marked unclassified; 62 items total lack an MFA group (59 unclassified + 3 partially classified) | Count discrepancy reconciled; profile the 62 against analysis records before assigning or excluding. |
| Crop mass balance | Check skipped | Check skipped because `mass_crops` has no crop-level `processing` input | P08 remains open. |

The recorded 2026-12-24 summary supports comparison of headline counts only. Earlier generated data files are gitignored and were overwritten by the current run, so exact prior MFA coordinates, uncertainty intervals, and row-level egg allocations are unavailable. The completed 2026-12-30 run and its warning inventory are documented in the linked run note.

## Related documentation

- `scripts/impute/README.md` — tier definitions and script placement.
- `scripts/FLAGS_REVIEW.md` — historical detail and provenance; not an active checklist.
- `scripts/backlog.md` — pointer to this register's authoritative queue.
