# Open Decisions and Workplan

This file gathers explicit TODOs and substantial unfinished work recorded in the repository, plus gaps identified while reviewing it. It is an index for follow-up, not a claim that every item remains open. Items marked **Verify** should be checked against the latest analysis, because some planning documents predate the current branch.

## Notes & priorities
Key additional research question

How do changes in production, storage, household allocation and consumption practices influence food availability, resource efficiency and environmental outcomes over time?

Stage 1 — Reconstruct and expand empirical model (Chapters 3 & 4)

- Production and consumption.
- Household allocation.
- Uncertainty estimates.
- Material flow accounts.
- Extend sales allocation with market information and community survey if possible.

Stage 2 — Add environmental accounting

Connect the flows to:
- Greenhouse gas emissions.
- Land use.
- Nutritional availability.
- Resource efficiency.

Stage 3 — Introduce dynamic behaviour

Build a simplified model of:
- Food production over time, using wave 5
- Storage and spoilage.
- Household food stocks.
- Consumption and allocation.
- Waste generation.

Stage 4 — Simulate scenarios

For example:
- use observed waste from the literature
- Improved storage infrastructure.
- Changes in production diversity.
- Reduced post-harvest losses.
- Changes in dietary patterns.
- Different food allocation strategies.
- Distance to sales points and markets

Stage 5 — Analyse uncertainty and trade-offs

Examine which assumptions drive results, whether interventions displace inefficiencies elsewhere, and which outcomes improve or deteriorate.

## Current repository context

- Reviewed on 2026-12-10, on branch `work/ch4-mfa-boot`; the working tree was clean.
- At review time this branch was 29 commits behind local `origin/main`, with one branch-only commit (`13dd814`, “add chapter 4 scripts”). Reconcile with `main` before treating this branch as the current project baseline.
- Project 01's README says its R pipeline is complete, while its session notes still list publication tasks and say Projects 02–04 are not started. Project 02 now contains a large Chapter 4 script collection. Treat the older sequence in the session notes as stale until checked.
- The repository has no current top-level project plan. Project 02's README describes restructuring but does not identify a canonical script or run order.

## Portfolio direction and project layers

The portfolio should show a clear progression from thesis work to new modelling capability. Keep the two layers visible in scope, scripts, assumptions, and outputs:

1. **Thesis improvement (Chapter 3 & 4 foundation):** restore and strengthen the analysis already conducted, with publication readiness as a possible outcome. Preserve the thesis sample and methods as the baseline while checking reproducibility, documenting decisions, and improving validation and presentation.
2. **Modelling extension (later add-on):** build a new question or method on that foundation to demonstrate skills relevant to food-system modelling roles. Keep new methods, assumptions, and outputs visibly separate from the thesis baseline and explain how they extend it.

For Chapter 4, use the excluded-household list from the original project as an inherited input for the thesis baseline. Record its provenance and verify that it matches the chapter's sample before use; do not make recreating every historical exclusion rule a prerequisite for restoring the analysis. Revisit the exclusion process as a separate validation or sensitivity task if needed.

R remains the working language for improving the thesis analysis. Python and SQL translations are **parked**: retain them as exploratory work, but do not spend time maintaining parity. Revisit either language only when a defined modelling extension gains a concrete capability, audience, or workflow from it. This lets their later use demonstrate a deliberate skill progression.

## Decisions to make

| ID | Open decision | Why it matters | Suggested next step |
|---|---|---|---|
| D01 | How should the portfolio show the progression from thesis improvement to added modelling capability? | The thesis baseline and later job-facing extension need distinct claims, methods, assumptions, and outputs. | **Direction set:** first improve the Chapter 4 thesis analysis for reproducibility and possible publication; then add a separate modelling extension. Define acceptance criteria for each phase as work proceeds. |
| D02 | Which Project 02 files are canonical among the multiple Chapter 4 Rmd/Qmd and overlapping numbered scripts? | There are 24 newly added files, with duplicate/alternate chapter documents and mixed naming conventions. | Compare versions, designate one entry point, and label/archive superseded drafts. |
| D03 | How should Project 02 carry Project 01's exclusion and imputation uncertainty (backlog B01)? | Project 01 notes explicitly flag downstream bias risk in Projects 02 and 03. | For the Chapter 4 thesis baseline, use and document the original excluded-household list. Later decide whether to audit or vary the exclusion process as a labelled sensitivity analysis; do not silently change the baseline sample. |
| D04 | Which data files are required for Chapter 4, and how should collaborators obtain them? | Chapter documents reference paths such as `data/c4/...` and `2_data/final/...`; these data are absent from this checkout. | Inventory every input, document source/access/placement, and make paths project-root relative. |
| D05 | Is Project 01's published/release checklist still open, and which outputs should be published? | Session notes include a pipeline rerun, README update, gitignore/output decision, and Tableau/HTML Sankey choice; current README status conflicts with those tasks. | Verify each item and close or retain it explicitly. |
| D06 | Which version of the Project 01 backlog is authoritative? | `scripts/backlog.md` has B01–B08; `docs/session_notes.md` additionally has B09 and more detailed items. Some descriptions/counts differ. | Consolidate IDs, counts, priorities, and status in one backlog; link the other document to it. |
| D07 | What are the intended scope and sequence for Projects 03 and 04? | Both READMEs say “In progress,” but their scripts folders contain only `.gitkeep` in this branch. Older session notes say 03 follows 02 and 04 follows 03. | Confirm dependency order and define a first deliverable for each project. |

## Project 01 — recorded work and open items

The Project 01 README describes the R pipeline as complete and the project as ready to publish. The following items are still explicitly recorded in backlog or session documentation. **Verify** means the current code/data state has not been re-audited here.

| ID | Priority in source | Work / gap | Status from repo notes | Source |
|---|---|---|---|---|
| P1-01 / B01 | High | Profile excluded vs included households; add imputation as a sensitivity case; rerun MFA and compare factor scores/conclusions. Flag effects in Projects 02 and 03. | Explicitly open; cross-project methodological limitation. | `01-smallholder-material-flow/scripts/backlog.md`; `docs/session_notes.md` |
| P1-02 / B02 | Medium | Review `na.rm = TRUE` uses in household construction and confirm structural zeros vs missing values. | Open in backlog; verify against current pipeline. | `scripts/backlog.md` |
| P1-03 / B03 | Low | Confirm milk density assumption (1.03 kg/L) against codebook or authoritative convention. | Open in backlog; another review log says a conversion was applied. Reconcile evidence before closing. | `scripts/backlog.md`; `scripts/FLAGS_REVIEW.md` |
| P1-04 / B04 | Medium | Review and consolidate the two archived weighting scripts into one canonical approach if needed for academic results. | Open in backlog. | `scripts/backlog.md` |
| P1-05 / B05 | Medium | Sensitivity-run processed-crop extraction rates (±10%); assess effect of assumed zero processing loss. | Open in backlog/session notes. | `scripts/backlog.md`; `docs/session_notes.md` |
| P1-06 / B06 | Low | Identify unclassified items present in analysis data; assign MFA groups or document exclusions. | Open; item count differs across files (~59 vs ~40), so establish the current count. | `scripts/backlog.md`; `docs/session_notes.md` |
| P1-07 / B07 | Low/post-portfolio | Decide whether to create one master item-group reference table with project-specific inclusion flags. | Explicitly deferred. | `scripts/backlog.md` |
| P1-08 / B08 | Low | Feed quantities mix fresh-weight crop feed and dry-matter animal feed; do not report the sum as dry matter. Revisit only if data supports conversion. | Limitation documented; not actionable with current survey detail. | `scripts/backlog.md`; `scripts/FLAGS_REVIEW.md` |
| P1-09 / B09 | Medium | Run crop-to-destination anti-join profiling; report counts and determine whether misalignment is systematic or expected reporting behaviour. | Present in session notes, absent from the shorter public backlog; verify whether completed. | `docs/session_notes.md` |
| P1-10 | High in review log | Validate the recall-based egg-consumption allocation against the original code supplied for Project 01. | Allocation is implemented in `scripts/impute/animal_products.R`; the 2026-12-24 register counts conflict with that implementation and need a fresh run. | `scripts/impute/animal_products.R`; `scripts/FLAGS_REVIEW.md` |
| P1-11 | High in review log | Confirm whether Alexander et al. edible weight includes offal to avoid double counting, or quantify via sensitivity analysis. | Explicitly unresolved in review log. | `scripts/FLAGS_REVIEW.md` |
| P1-12 | High in review log | Check codebook definitions for `ag3b_01b == 2` and the “crop produces no residue” response category. | Explicitly unresolved in review log. | `scripts/FLAGS_REVIEW.md` |
| P1-13 | Medium in review log | Resolve missing item density/conversion factors and profile their effect; confirm tethering definition; consolidate duplicate feed fraction tables. | Explicitly listed as actions; verify if subsequently resolved. | `scripts/FLAGS_REVIEW.md` |
| P1-14 | Medium in review log | Profile crop/destination misalignment, `na.rm` impact, and household-spine completeness against the sample frame where data permits. | Explicitly listed; overlaps B01/B09 and needs deduplication. | `scripts/FLAGS_REVIEW.md` |
| P1-15 | Open code decision | For animal types without an FAO feed-fraction match, decide whether to use a surrogate or leave feed as NA; report affected types/records. | Code asks for a decision. | `scripts/impute/animals.R` |
| P1-16 | Small publication TODOs | Confirm `arrow` install note; decide whether HTML outputs belong in repo; rerun pipeline from scratch; update README status; add Tableau/HTML Sankey link; confirm exclusion audit runs with required `households.rds`. | All unchecked in session notes; verify current state before action. | `docs/session_notes.md` |

### Project 01 sequence proposed by the recorded work

1. Reconcile the branch with the later Project 01 work on `main`; resolve conflicts and identify the current pipeline.
2. Verify P1-10 through P1-16 high-priority methodological/code decisions and reconcile the review log with the backlog. For P1-10, compare the current recall-based allocation with the original code and refresh its run diagnostics.
3. Decide scope for B01 and run exclusion/imputation sensitivity if included in the release.
4. Run and document the outstanding audits/sensitivity analyses (B02–B06, B09, and overlapping review-log items).
5. Complete only the publication checklist items that remain applicable; update README claims to match delivered artifacts.

## Project 02 — Chapter 4 work in progress

The branch-only commit adds 24 R/Rmd/Qmd files (about 14.4k lines) under `02-survey-harmonisation/scripts/`. The content covers data preparation, alternative bootstrapping methods, comparisons/matching, MFA, tables, Sankey outputs, and Chapter 4 narrative. This appears to be imported thesis analysis; it is not yet presented in the repo as one documented, reproducible pipeline.

| ID | Gap / task | Evidence and next step |
|---|---|---|
| P2-01 | Choose the authoritative Chapter 4 document and analysis scripts. | `04-chap4.Rmd`, `Chapter 4.qmd`, and `Chapter 4 - new.qmd` coexist, alongside duplicate-style numbered scripts. Compare outputs/logic and designate canonical versions. |
| P2-02 | Document execution order, dependencies, and a single entry point. | README says restructuring is in progress; there is no Project 02 script index or run guide. |
| P2-03 | Inventory missing input data and paths. | Chapter sources use `data/c4/...` and `2_data/final/...`; no such input directories are present in this checkout. Add an input manifest and setup instructions without committing restricted/raw data. |
| P2-04 | Make paths portable and outputs reproducible. | Review source/read/write paths in the selected scripts; use documented repo-root paths and state expected outputs. No end-to-end run was performed for this review. |
| P2-05 | Carry Project 01 limitations into the Project 02 sample definition. | Session notes explicitly request a B01 flag wherever exclusions affect downstream estimates. Confirm whether the selected Chapter 4 scripts already do this and document the consequence. |
| P2-06 | Resolve local TODOs about pregnancy values. | Three TODO comments in `00_aFMe.R` question whether pregnancy adjustments belong in the energy requirement calculation. Decide once and apply consistently if appropriate. |
| P2-07 | Clarify analytic method and outputs against the README. | README describes bootstrapping and confidence intervals but no canonical implementation is identified. Link the documented method to selected scripts and generated tables/figures. |

### Chapter 4 restart plan

The next work session should first close the Project 01 assumptions and imputation decisions that affect the thesis foundation, then clarify how Chapter 4's inherited exclusion list fits the current approach. Do not use exact thesis-number matching as an acceptance criterion because the current approach has already changed. Keep a visible `thesis foundation` versus `modelling extension` distinction in the eventual project guide and output structure.

1. **Review the open missing-data decisions.** Work through M01–M04 and M06–M08 in [`data/reference/imputation_decisions_M01-M08.csv`](data/reference/imputation_decisions_M01-M08.csv), using the assumptions register for context. Validate M05's recall-based egg allocation in `impute/animal_products.R` against the original code supplied for Project 01, then refresh its method counts and failure diagnostics. Record remaining values/methods, sources, and rationale, then implement approved handling in the linked scripts.
2. **Recover the Chapter 4 exclusion list.** Locate the original project's `excl_3b.csv` (already referenced by `Chapter 4 - new.qmd`), make it available through the documented local-data setup, and record its source/version. Check household IDs, row count, and uniqueness.
3. **Map the list to the current approach.** Identify which inherited exclusions still apply, which differ, and why. Document this boundary; do not require exact result matching where methods or sample handling have changed.
4. **Inventory Chapter 4 inputs and entry point.** Resolve P2-01 to P2-04: identify the canonical chapter document and supporting scripts, list required inputs, and make their paths project-root relative.
5. **Improve the thesis layer.** Address confirmed reproducibility issues, clarify assumptions and exclusions, validate calculations, and edit methods/results for publication readiness. Keep changes traceable to the thesis while describing justified differences in the current approach.
6. **Close the boundary and define the extension.** Mark the thesis foundation and known limitations. Put changed exclusion logic, additional sensitivity analysis, or a new modelling question in a separately named extension with its own methods and outputs. Use Python or SQL only if that extension has a specific added capability or job-relevant purpose.

**Resume note:** Begin with the M01–M08 decision sheet and assumptions register. After those decisions are implemented, find the old `excl_3b.csv` and document how its exclusions map to the current approach. Then create the Chapter 4 input manifest and select the canonical document. Numerical agreement with the thesis is not the goal where the approach has changed.

## Projects 03 and 04 — substantial gaps

- **Project 03:** README describes MFA plus hierarchical clustering, but `scripts/` is empty in this branch. Define inputs from Projects 01 and 02, select a reproducible pipeline entry point, and decide how B01 exclusion sensitivity affects clustering and segment interpretation.
- **Project 04:** README describes waste, nutrient, and carbon calculations, but `scripts/` is empty in this branch. Identify the dataset/access constraints, required conversion/reference tables, and an initial reproducible deliverable.
- Python and SQL translations exist for Project 01 but are parked. Update portfolio-facing status when next editing the root README; retain them as experiments and revisit only where they add value to a defined modelling extension.

## Documentation and consistency cleanup

- Replace or date-stamp the old Project 01 session sequence (“02 not started”) and distinguish historical notes from active tasks.
- Consolidate duplicate Project 01 backlogs and review-log tasks; normalize B06 counts and mark items closed only with evidence.
- Align Project 01 README, session notes, and backlog about whether it is complete, ready to publish, or awaiting checks.
- Add one current project status/workplan index at the repo root and link each project README to its live task list.
- Clarify whether “complete” means code exists, code runs with obtainable data, or outputs/methods have been validated; use one definition across project READMEs.

## Not done as part of this inventory

No analysis pipeline was executed and no analytical decisions were made. Items above are transcribed or inferred from repository evidence and should be closed only after the relevant code, data availability, and results are checked.
