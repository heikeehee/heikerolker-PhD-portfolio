# Imputation tiers

The pipeline separates survey preparation from estimation. `clean/` harmonizes raw survey fields and writes section-level inputs. Imputation and assumption-driven derived estimates belong in `impute/`, with each output retaining its assumptions and provenance.

## Tiers

1. **Survey-backed completion and reconciliation.** Uses skip patterns, related reported values, or explicitly documented record corrections. It must not silently replace an unknown with zero. Examples now include processed-product input allocation, milk disposition reconciliation, and the recorded household corrections.
2. **Reference-based estimation.** Applies external conversion factors or domain parameters to derive quantities absent from the survey. Examples include carcass component shares, feed fractions, egg requirements, and crop extraction rates.
3. **External or model-based estimates.** Joins external potential-yield/reference data or applies statistical models. Yield-gap estimates currently sit here.

Tiers describe the evidence used by a transformation, not how certain the resulting value is. Every Tier 1 or 2 rule still needs a source, affected-record flag where feasible, and a sensitivity check when the assumption can change substantive results.

## Current placement

- `crops.R`: Tier 1 area reconciliation and derived crop/tree quantities.
- `recall.R`: Tier 2 literature/reference-based conversion to kilograms.
- `animals.R`: Tier 1 tethering reconciliation and Tier 2 carcass/feed estimates.
- `ag_produce.R`: Tier 1 reported-input reconciliation and Tier 2 unit conversions.
- `animal_products.R`: Tier 1 hide/egg reconciliation and Tier 2 egg/feed parameters.
- `milk.R`: Tier 1 survey reconciliation and Tier 2 uncertainty/feed assumptions.
- `destinations.R`: Tier 1 documented correction, disposition aggregation, and Tier 2 residue estimation.
- `processed_crops.R`: Tier 2 extraction-rate split.
- `yield_gap.R`: Tier 3 external potential-yield estimate.

Explicit gateway-based structural-zero recodes remain in some clean scripts where they directly encode survey skip logic. The remaining cross-section derived values in `clean/animals.R` and `clean/destinations.R` should be reviewed in a later pass; this first refactor moved the assumption-heavy calculations and external-factor estimation.
