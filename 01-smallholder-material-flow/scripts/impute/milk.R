# TIER 1–2: Milk reconciliation, uncertainty estimates, and feed requirements.
source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))
dir.create(here::here("data", "processed", "01", "impute"), showWarnings = FALSE, recursive = TRUE)
milk <- readRDS(here::here("data", "processed", "01", "clean", "milk.rds"))

# TIER 1: documented record-level completion from other reported milk fields.
milk <- milk %>%
  mutate(
    av = ifelse(y4_hhid == "1001-001", lo, av),
    av = ifelse(y4_hhid == "1002-001", (lo + hi) / 2, av),
    av = ifelse(y4_hhid == "2943-001", consumed + sold + processed, av)
  )
# =============================================================================
# SECTION 2: MILK QUANTITY RECONCILIATION AND UNCERTAINTY
# Derive a representative average production estimate using av, hi, lo, and
# the sum of reported dispositions (consumed + sold + processed)
# =============================================================================

cleaned_data <- milk %>%
  mutate(
    # Replace processed with psold if processed < psold (sold > what was processed — data inconsistency)
    # TIER 1: Resolve reported disposition inconsistency using the reported sales value.
    processed_new    = ifelse(processed < psold, psold, processed),
    processed_new    = replace_na(processed_new, 0),
    smd1             = consumed + sold + processed_new,   # sum of all dispositions

    # Fallback average: use smd1 when av is missing
    av_with_fallback = ifelse(is.na(av), smd1, av),

    # Multiple average estimates (documented for transparency)
    simple_av    = (av_with_fallback + hi + lo) / 3,
    weighted_av  = ifelse(is.na(av), smd1, 0.8 * av + 0.2 * smd1),
    geo_av       = ifelse(is.na(av), sqrt(smd1 * smd1), sqrt(av * smd1)),

    # Constrain average to plausible range [lo, hi]
    corrected_avg = ifelse(
      is.na(av_with_fallback) | is.na(lo) | is.na(hi),
      av_with_fallback,
      pmin(pmax(av_with_fallback, lo), hi)
    ),
    corrected_min = ifelse(is.na(lo) | is.na(corrected_avg), lo, pmin(lo, corrected_avg)),
    corrected_max = ifelse(is.na(hi) | is.na(corrected_avg), hi, pmax(hi, corrected_avg)),

    # Uncertainty: range / 4 approximation (assumes normal distribution)
    # TIER 2: Range-based uncertainty approximation.
    range = ifelse(is.na(corrected_max) | is.na(corrected_min), NA, corrected_max - corrected_min),
    SD    = ifelse(is.na(range), NA, range / 4),

    # Representative production value
    # TIER 1: Survey-value reconciliation rule.
    new_av = ifelse(
      av == smd1, av,
      0.2 * corrected_min + 0.6 * corrected_avg + 0.2 * corrected_max
    )
  )

# Exclusion flags
excl_milk <- cleaned_data %>%
  mutate(
    processed_new = ifelse(processed < psold, psold, processed),
    processed_new = replace_na(processed_new, 0),
    smd1          = consumed + sold + processed_new
  ) %>%
  filter(milked > 0) %>%
  select(y4_hhid, lvstckcat, corrected_avg, corrected_min, corrected_max,
         ends_with("av"), av_with_fallback, SD, consumed, sold, processed, psold, period, milked) %>%
  dplyr::rename(mean = new_av) %>%
  mutate(
    processed_new = ifelse(processed < psold, psold, processed),
    processed_new = replace_na(processed_new, 0),
    smd1          = consumed + sold + processed_new
  ) %>%
  mutate(
    excl = fcase(
      # EXCLUSION E07: exclusion rules for milk — thresholds based on physiological plausibility
      # Type: unclear — FLAG (thresholds not codebook-specified)
      # Profiled in: 05_exclusions_audit.R
      period > 310 & milked == 1,                                          "Implausible",
      smd1 > 7    & milked == 1,                                           "Implausible",
      mean * 1.2 < consumed | mean * 1.2 < sold | mean * 1.2 < processed_new, "Data inconsistent",
      smd1 > mean * 1.5,                                                   "Excessive milk use",
      smd1 <= mean * 0.5,                                                  "Milk unaccounted"
    ),
    item = paste("milk", lvstckcat, sep = " - ")
  ) %>%
  select(y4_hhid, item, excl)

write.csv(excl_milk,
          here::here("data", "processed", "01", "impute", "excl_milk.csv"),
          row.names = FALSE)

# =============================================================================
# SECTION 3: ANNUALISED MASS MILK
# =============================================================================

mass_milk <- cleaned_data %>%
  mutate_if(is.numeric, ~replace(., is.na(.), 0)) %>%
  dplyr::rename(type = lvstckcat) %>%
  mutate(
    milkwa      = av * period,             # unadjusted annual milk (for comparison)
    milk        = new_av * period,         # adjusted annual milk using new_av
    SD          = SD * period,
    consumed    = consumed  * period,
    sold        = sold      * period,
    psold       = psold     * period,
    processed   = processed * period,
    processed_new = ifelse(processed < psold, psold, processed),
    smd1        = consumed + sold + processed_new,
    # If milk estimate is 0 but dispositions exist, use dispositions as floor
    milk        = ifelse(milk == 0 & smd1 > 0, smd1, milk),
    missing     = milk - smd1
  )

saveRDS(mass_milk, here::here("data", "processed", "01", "impute", "mass_milk.rds"), compress = TRUE)

# =============================================================================
# SECTION 4: MILK FEED REQUIREMENTS
# ⚠️ CROSS-SECTION DEPENDENCY
# This script uses feed_short from clean/animals.R.
# This should move to 04_build_households.R when that script is written.
# Retained here temporarily to keep pipeline runnable.
# 🚩 FLAG [CROSS-SECTION]: move to 04_build_households.R at stage 3
# =============================================================================

f <- readRDS(here::here("data", "processed", "01", "impute", "feed_short.rds"))

# Feed fractions by animal type and feeding practice
# Source: @Opio.2013 p.119 (small ruminants), p.117 (dairy cattle)
# TIER 2: Literature-based feed allocation fractions.
smrum <- data.table(
  feed1  = c("only feeding (no grazing/scavenging)",
             "mainly grazing/scavenging w/ some feeding",
             "only grazing/scavenging",
             "mainly feeding w/ some grazing/scavenging",
             "tethering"),
  feed   = c(1, 0.35, 0, 0.65, 0.5),
  grazed = c(0, 0.65, 1, 0.35, 0.5),
  type   = "small ruminants"
)

lgrum <- data.table(
  feed1  = c("only feeding (no grazing/scavenging)",
             "mainly grazing/scavenging w/ some feeding",
             "only grazing/scavenging",
             "mainly feeding w/ some grazing/scavenging",
             "tethering"),
  feed   = c(1, 0.25, 0, 0.75, 0.5),
  grazed = c(0, 0.75, 1, 0.25, 0.5),
  type   = "large ruminants"
)

milkfeed <- bind_rows(smrum, lgrum)

milk3    <- setDT(mass_milk)
mf       <- f[milk3, on = c("y4_hhid", "type")]
mf       <- milkfeed[mf, on = c("type", "feed1")]

# 🚩 FLAG ASSUMPTION: Feed conversion ratio 0.7 kg DM / kg milk from @Alexander.2016.
# Applied uniformly to small and large ruminants — no differentiation.
mass_milk_final <- upData(mf,
  need   = milk * 0.7,
  feed   = need * feed,
  grazed = need * grazed,
  labels = .q(
    feed   = "Quantity of feed consumed in DM",
    grazed = "Quantity grazed/scavenged in DM",
    need   = "Quantity DM needed to produce milk"
  ),
  units = .q(
    feed   = "kg DM",
    grazed = "kg DM",
    need   = "kg DM",
    milk   = kg
  ),
  drop = .q(feed1)
)

# --- UNIT CONVERSION: milk litres → kg ---
# Conversion factor: 1.03 kg per litre (density of fresh whole milk)
# Source: FAO Food Balance Sheet conventions / Codex Alimentarius
# 🚩 FLAG [ASSUMPTION]: density value 1.03 assumed — confirm against LSMS-ISA documentation
# 🚩 FLAG [UNIT]: all milk quantities downstream are in kg after this point — verify no double conversion
mass_milk_final <- mass_milk_final |>
  mutate(across(c(milk, milkwa, SD, consumed, sold, psold, processed, processed_new, smd1, missing),
                ~ . * 1.03, .names = "{.col}_kg"))
# milkwa = "unadjusted" milk estimate (av × period); milk = adjusted estimate (new_av × period)
# NOTE: drop original litre columns after confirming conversion is correct

saveRDS(mass_milk_final, here::here("data", "processed", "01", "impute", "mass_milk_final.rds"),
        compress = TRUE)

message("impute/milk.R: milk estimates saved.")
