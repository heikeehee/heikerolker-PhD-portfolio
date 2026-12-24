# =============================================================================
# clean/milk.R
# PURPOSE: Clean milk production and destination survey section
# INPUT:   raw$milk from 01_load_raw.R
#          clean/animals_fin.rds (for cross-referencing milking numbers)
#          impute/feed_short.rds (used later by impute/milk.R)
# OUTPUT:  data/processed/01/clean/milk.rds (base cleaned survey records)
# SECTION: lf_sec_06 — livestock milk production (Section 6)
# NOTE:    Milk reconciliation and feed estimates are in impute/milk.R.
# =============================================================================


source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))

dir.create(here::here("data", "processed", "01", "clean"), showWarnings = FALSE, recursive = TRUE)

# =============================================================================
# SECTION 1: LOAD AND RENAME (lf_sec_06)
# =============================================================================

lf_sec_06 <- raw$milk$lf_sec_06
milk       <- clean_up(lf_sec_06)

milk <- upData(milk,
  rename = .q(
    lf06_01  = milked,
    lf06_02  = length,
    lf06_03  = av,
    lf06_04_2 = hi,
    lf06_05_2 = lo,
    lf06_07  = consumed,
    lf06_08  = sold,
    lf06_09  = processed,
    lf06_10  = psold,
    lf06_11  = value,
    lf06_12_1 = buyer1,
    lf06_12_2 = buyer2
  ),

  # Derived annualised quantities
  # 🚩 FLAG UNIT: 30.437 days/month — standard average, not Tanzania-specific.
  period      = length * 30.437,        # days milked per production period
  milk        = period * av,            # total annual milk (using average)
  milk_lo     = period * lo,
  milk_hi     = period * hi,
  consumed_a  = consumed  * period,
  sold_a      = sold      * period,
  processed_a = processed * period,
  psold_a     = psold     * period,
  output      = milk / milked,          # milk per animal
  ava         = av / milked,            # average per animal
  value_a     = value * period,

  labels = .q(
    milked      = "Number of animals milked in past 12 mo",
    length      = "Average number of mo animals were milked for",
    av          = "Average milk production per day per type of animal",
    hi          = "Highest milk production",
    lo          = "Lowest milk production",
    consumed    = "Quantity consumed per day",
    sold        = "Quantity sold per day",
    processed   = "Quantity of milk converted into produce per day",
    psold       = "Quantity of milk products sold per day",
    period      = "Period of milking",
    milk        = "Total annual quantity of milk produced",
    milk_lo     = "Total estimate with lowest month",
    milk_hi     = "Total estimate with highest month",
    consumed_a  = "Annual consumption based on milking period",
    sold_a      = "Annual sales based on milking period",
    output      = "Estimate of milk per animal",
    ava         = "Average quantity per animal"
  ),
  units = .q(
    av          = `l/day`,
    hi          = `l/day`,
    lo          = `l/day`,
    consumed    = `l/day`,
    sold        = `l/day`,
    processed   = `l/day`,
    psold       = `l/day`,
    milk        = l,
    consumed_a  = l,
    sold_a      = l,
    ava         = l
  )
)

# Keep only milkable species (large and small ruminants)
# EXCLUSION E06: non-ruminant livestock categories dropped from milk section
# Type: structural zero (non-ruminants do not produce milk in this context)
# Profiled in: 05_exclusions_audit.R
milk <- milk[lvstckcat == "large ruminants" | lvstckcat == "small ruminants"]

saveRDS(milk, here::here("data", "processed", "01", "clean", "milk.rds"), compress = TRUE)

message("clean/milk.R: base milk survey records cleaned and saved.")
