# 02 — Survey Harmonisation

**Producing comparable household consumption estimates from two survey instruments with different recall periods**

---

## Business Relevance

Survey data from different collection instruments rarely align out of the box. Differences in recall periods, unit conventions, and food category definitions create gaps that, if ignored, produce misleading comparisons. This project addresses a practical data integration challenge — linking agricultural production recall data (12-month) to household consumption recall data (7-day) — using a statistically rigorous method that produces comparable estimates while quantifying the uncertainty introduced by the mismatch. This kind of harmonisation work is directly relevant to organisations managing multiple data streams, running longitudinal studies, or reporting against frameworks that require consistent household-level indicators.

---

## Data Sources

Data is sourced from the **World Bank LSMS-ISA** Tanzania National Panel Survey (TNPS), specifically the agricultural production and household consumption modules, which use different recall periods.

- Source: [https://www.worldbank.org/en/programs/lsms/initiatives/lsms-ISA](https://www.worldbank.org/en/programs/lsms/initiatives/lsms-ISA)
- Data is **not stored in this repository** — see `data/README.md` for download and setup instructions.

---

## Analytical Approach

The two survey instruments record the same households using different time windows: agricultural production is recalled over a 12-month period, while consumption is recorded over a 7-day recall. Directly dividing annual production by 52 to get a weekly equivalent introduces bias, because production and consumption are not evenly distributed across the year.

To reconcile this, the analysis uses **bootstrapping** — a resampling technique that repeatedly draws from the observed data to estimate the likely range of weekly consumption equivalents consistent with the annual production figures. This produces harmonised estimates that can be used alongside the consumption recall data without assuming uniform distribution. The method is transparent and reproducible, and the uncertainty introduced by the harmonisation step is carried forward explicitly.

---

## Key Outputs

- Harmonised household-level consumption estimates, annualised from 7-day recall data and made comparable with 12-month production recall
- Confidence intervals on harmonised estimates reflecting recall-period uncertainty
- Documented decision log for unit conversion and food category alignment

---

## Tools Used

- **R** — primary language for harmonisation and bootstrapping
- **Python and SQL** — exploratory translations are parked while the thesis analysis is improved. Revisit them for a later modelling extension only where they add a clear capability or job-relevant example.

## Development Layers

This project is developed in two visibly separate layers so the portfolio shows the progression from thesis work to additional modelling capability:

1. **Chapter 4 thesis improvement:** recover and reproduce the original analysis, improve its reproducibility and validation, and prepare it for possible publication. The original excluded-household list is an inherited input to the baseline. Its provenance and match to the chapter sample must be recorded; reconstructing all historical exclusion steps is not a prerequisite for the first reproduction.
2. **Modelling extension:** after the thesis baseline is stable, add a distinct question or method relevant to food-system modelling roles. Keep its assumptions, scripts, and outputs separate and explain how it builds on Chapter 4.

The immediate restart steps are in [`DECISIONS_AND_WORKPLAN.md`](../DECISIONS_AND_WORKPLAN.md#chapter-4-restart-plan).

---

## Project Status

**Thesis improvement in progress.** The first target is a reproducible Chapter 4 baseline using the original excluded-household list. Additional modelling work and language translations are deferred to a separate extension.

---

## How This Builds on Other Projects

This project depends on outputs from `01-smallholder-material-flow` (production-side data). Harmonised outputs feed into `03-food-system-segmentation`.
