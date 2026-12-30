# TIER 1–2: Animal-product reconciliation and assumption-based estimates.
source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))
dir.create(here::here("data", "processed", "01", "impute"), showWarnings = FALSE, recursive = TRUE)
produce <- readRDS(here::here("data", "processed", "01", "clean", "produce.rds"))

# TIER 1: apply survey skip-pattern zeros to skipped quantities.
produce$produced[produce$lf08_01 == "no"] <- 0
produce$sold[produce$lf08_04 == "no"] <- 0
# =============================================================================
# SECTION 2: HIDES
# Match hides production to slaughtered animal types
# ⚠️ CROSS-SECTION DEPENDENCY
# This script uses wa (carcass breakdown) and animals_fin (slaughter counts)
# from clean/animals.R outputs.
# This should move to 04_build_households.R when that script is written.
# Retained here temporarily to keep pipeline runnable.
# 🚩 FLAG [CROSS-SECTION]: move to 04_build_households.R at stage 3
# =============================================================================

wa          <- readRDS(here::here("data", "processed", "01", "impute", "wa.rds"))
animals_sub <- readRDS(here::here("data", "processed", "01", "clean", "animals_fin.rds"))

# Extract hides from produce
hides <- produce[productid == "skin / hides"]

# Slaughter info (animals slaughtered for household consumption, not sold)
ah <- wa[, .(y4_hhid, type, lvstckid, slaughter, hides, ssold)]
ah[, slaughter := slaughter - ssold]  # only animals slaughtered for assumed consumption
ah[, slaughter := adlab(slaughter, "Animals slaughtered for assumed consumption only")]

# Collapse to household-type level (hides are recorded at hh level)
ah <- ah[, lapply(.SD, sm), .SDcols = is.numeric, by = .(y4_hhid, type)]

# Pivot slaughter counts wide by animal type
sl <- ah %>%
  spread(type, slaughter) %>%
  select(!c(poultry, `other animals`, pigs, hides)) %>%
  dplyr::rename(lgrm = `large ruminants`, smrm = `small ruminants`) %>%
  mutate(
    smrm = as.numeric(replace_na(smrm, 0)),
    lgrm = as.numeric(replace_na(lgrm, 0))
  ) %>%
  group_by(y4_hhid) %>%
  summarise(smrm = sum(smrm), lgrm = sum(lgrm))

# Pivot hides weights wide
hi <- ah %>%
  select(!slaughter) %>%
  spread(type, hides) %>%
  select(!c(poultry, `other animals`, pigs)) %>%
  dplyr::rename(hlgrm = `large ruminants`, hsmrm = `small ruminants`)

# Merge hides with slaughter counts and hide weights
hides <- merge(hides, sl, by = "y4_hhid", all = TRUE)
hides <- merge(hides, hi, by = "y4_hhid", all = TRUE)

# Annual production in pieces and kg/litre
hides[, `:=` (
  pieces = ifelse(unit == "pieces", produced * length, NA),
  total  = ifelse(unit == "kgs" | unit == "litres", produced * length, NA)
)]
hides[, `:=` (pieces = as.double(pieces), total = as.double(total))]

# 🚩 FLAG ASSUMPTION: Allocation logic assigns hides to animal type based on
# matching reported piece count to slaughter numbers. Multiple fcase() branches
# handle partial matching. Logic is heuristic — not codebook-derived.
hides[, `:=` (
  weight = fcase(
    pieces <= lgrm,                               hlgrm,
    pieces <= smrm,                               hsmrm,
    pieces > smrm & (is.na(lgrm) | lgrm == 0),   hsmrm / pieces * smrm,
    pieces > lgrm & (is.na(smrm) | smrm == 0),   hlgrm / pieces * lgrm,
    pieces >= (smrm + lgrm),                      hsmrm + hlgrm,
    total  <= hlgrm & hsmrm == 0,                 total,
    total  <= hsmrm & hlgrm == 0,                 total,
    total  >  hlgrm & hsmrm == 0,                 hlgrm,
    total  >  hsmrm & hlgrm == 0,                 hsmrm,
    total  <  (hsmrm + hlgrm),                    total,
    total  >  (hsmrm + hlgrm),                    hsmrm + hlgrm
  ),
  type = fcase(
    pieces <= lgrm,                               "large ruminants",
    pieces <= smrm,                               "small ruminants",
    pieces > smrm & (is.na(lgrm) | lgrm == 0),   "small ruminants",
    pieces > lgrm & (is.na(smrm) | smrm == 0),   "large ruminants",
    total  <= hlgrm & hsmrm == 0,                 "large ruminants",
    total  <= hsmrm & hlgrm == 0,                 "small ruminants",
    total  >= hlgrm & hsmrm == 0,                 "large ruminants",
    total  >= hsmrm & hlgrm == 0,                 "small ruminants"
  )
)]

# Proportion sold
hides[, perc_sold := fcase(
  unit == "kgs" | unit == "litres", sold / total,
  unit == "pieces",                  sold / pieces
)]
hides[, weight_sold := ifelse(sold == 0, 0, perc_sold * weight)]
hides[, weight_sold := ifelse(is.na(weight_sold), 0, weight_sold)]
hides[, missing     := weight - weight_sold]

hides <- upData(hides,
  labels = .q(
    total       = "Total quantity produced annually (kg or litre)",
    perc_sold   = "Percentage of skins/hides production sold",
    pieces      = "Annual production of hides in pieces as reported",
    missing     = "Quantities unaccounted, assumed consumed"
  ),
  units = .q(
    total       = kg,
    weight_sold = kg
  ),
  drop = .q(smrm, lgrm, hsmrm, hlgrm, lf08_08_2, lf08_08_1, lf08_06,
            unit, unitsold, lf08_04, length, produced, lf08_01, sold)
)

hides <- upData(hides,
  rename = .q(weight = produced, weight_sold = sold),
  drop   = .q(pieces, total, perc_sold)
)

# EXCLUSION E05: hides[produced == 0] dropped
# Type: structural zero | missing data — FLAG
# Profiled in: 05_exclusions_audit.R
hides <- hides[produced > 0]

saveRDS(hides, here::here("data", "processed", "01", "impute", "hides.rds"), compress = TRUE)

# --------------------------------------------------------------------------
# Assemble hides with slaughter info (mass_hides_long / mass_hides)
# --------------------------------------------------------------------------

slaughter <- wa[slaughter > 0]
meat      <- slaughter[, .(y4_hhid, type, lvstckid, slaughter, weight, hides, sold_weight)]
hime      <- hides[, .(y4_hhid, type, pprod = produced, sold2 = sold, missing)]
hime      <- hime[pprod > 0]
meatt     <- meat[, lapply(.SD, sm), .SDcols = is.numeric, by = .(y4_hhid, type)]
himeatt   <- merge(hime, meatt, by = c("y4_hhid", "type"), all = TRUE)

# Households with no matched animal type — split across ruminants manually
hides_hh  <- himeatt[is.na(type)]
hides_hh  <- hides_hh[, .(y4_hhid, pprod, sold2, missing)]
rumsonly  <- meatt[type == "large ruminants" | type == "small ruminants"]
manualfix <- rumsonly[hides_hh, on = .(y4_hhid)]
sums      <- manualfix[, lapply(.SD, sm), .SDcols = is.numeric, by = .(y4_hhid)]

manualfix[, `:=` (pprod_new = hides, perc_sold = sold2 / pprod / 2)]

# TIER 1: Explicit record-level allocation rule; retained as a visible correction.
manualfix$pprod_new[which(manualfix$y4_hhid == "7294-001" & manualfix$type == "large ruminants")] <- 1.5
manualfix$pprod_new[which(manualfix$y4_hhid == "7294-001" & manualfix$type == "small ruminants")] <- 1.5
manualfix$pprod_new[which(manualfix$y4_hhid == "8014-001" & manualfix$type == "large ruminants")] <- 0
manualfix$pprod_new[which(manualfix$y4_hhid == "8014-001" & manualfix$type == "small ruminants")] <- 5
manualfix$pprod_new[which(manualfix$y4_hhid == "4764-001" & manualfix$type == "large ruminants")] <- 1
manualfix$pprod_new[which(manualfix$y4_hhid == "4764-001" & manualfix$type == "small ruminants")] <- 1

manualfix[, sold_new := perc_sold * pprod_new]
manualfix[, .q(pprod, sold2, perc_sold) := NULL]
manualfix <- upData(manualfix, rename = .q(sold_new = sold2, pprod_new = pprod))
manualfix[, sold2    := replace_na(sold2, 0)]
manualfix[, missing  := pprod - sold2]

# Combine manually fixed with remainder
new  <- dplyr::anti_join(himeatt, manualfix, by = c("y4_hhid", "type"))
new  <- new[, .(y4_hhid, type, weight, hides, sold_weight, pprod, sold2, missing)]
new[, missing := as.double(missing)]
meat_combined <- bind_rows(manualfix, new)

# Merge with slaughter component info
meat_sl    <- slaughter[, .(type, y4_hhid, meat, offal, hides, inedible)]
meat_sl    <- meat_sl[, lapply(.SD, sm), .SDcols = is.numeric, by = .(y4_hhid, type)]

mass_hides_long <- upData(meat_combined,
  labels = .q(
    weight      = "Total weight of animals slaughtered",
    hides       = "Estimate of total hides",
    sold_weight = "Live weight of animals slaughtered",
    pprod       = "Weight of hides produced from slaughter",
    sold2       = "Weight of hides sold",
    missing     = "Hides not sold (assumed for household)"
  )
)

mass_hides <- mass_hides_long %>%
  left_join(select(hides, y4_hhid, produced), by = "y4_hhid") %>%
  mutate(
    rel_prod = pprod / produced,
    rel_prod = ifelse(produced > 0 & is.na(rel_prod), 0, rel_prod)
  ) %>%
  select(!c(produced, weight, sold_weight)) %>%
  filter((type == "small ruminants" | type == "large ruminants") & !is.na(pprod))

mass_hides[, rel_prod := adlab(rel_prod,
  "Proportion of hides produced from total (i.e. not slaughter)")]

saveRDS(mass_hides,      here::here("data", "processed", "01", "impute", "mass_hides.rds"),      compress = TRUE)
saveRDS(mass_hides_long, here::here("data", "processed", "01", "impute", "mass_hides_long.rds"), compress = TRUE)

# =============================================================================
# SECTION 3: EGGS
# ⚠️ CROSS-SECTION DEPENDENCY
# This script uses animals_fin and feed_short from clean/animals.R.
# This should move to 04_build_households.R when that script is written.
# Retained here temporarily to keep pipeline runnable.
# 🚩 FLAG [CROSS-SECTION]: move to 04_build_households.R at stage 3
# =============================================================================

animals_fin <- readRDS(here::here("data", "processed", "01", "clean", "animals_fin.rds"))
f           <- readRDS(here::here("data", "processed", "01", "impute", "feed_short.rds"))

# Feed coefficients for poultry (backyard, @MacLeod.2013 p.107)
# TIER 2: Literature-based poultry feed fractions.
chicken <- data.table(
  feed1  = c("only feeding (no grazing/scavenging)",
             "mainly grazing/scavenging w/ some feeding",
             "only grazing/scavenging",
             "mainly feeding w/ some grazing/scavenging",
             "tethering"),
  type   = "poultry",
  feed   = c(1, 0.4, 0, 0.6, 0.5),
  grazed = c(0, 0.6, 1, 0.4, 0.5)
)

# Poultry ownership summary for exclusion checks
ae <- animals_fin[, .(y4_hhid, type, lvstckid, current, max_owned)]
ae <- ae[type == "poultry"]
ae <- ae[, lapply(.SD, sm), .SDcols = is.numeric, by = .(y4_hhid, type)]

produce[, produced := as.numeric(produced)]
produce[, sold     := as.numeric(sold)]
e <- produce[productid == "eggs"]

# Unit conversion: pieces/litres → kg
# 🚩 FLAG ASSUMPTION: Egg weight 41.26g from @MacLeod.2013 p.105 — SSA average.
# Not Tanzania-specific; may differ by breed/management.
e <- upData(e,
  produced_new = fcase(
    unit == "kgs",    produced * length,
    unit == "pieces", produced * 41.26 / 1000 * length,
    unit == "litres", produced * 1.03 * length
  ),
  sold_new = fcase(
    unitsold == "kgs",    sold,
    unitsold == "pieces", sold * 41.26 / 1000,
    unitsold == "litres", sold * 1.03
  ),
  sold_new = ifelse(sold == 0, 0, sold_new),
  n_eggs   = produced_new / 0.04126 / length,
  N_eggs   = produced_new / 0.04126,
  labels = .q(
    produced_new = "Annual quantity produced",
    sold_new     = "Annual quantity sold",
    n_eggs       = "Number of eggs per month",
    N_eggs       = "Total quantity of eggs produced"
  ),
  units = .q(
    produced_new = kg,
    sold_new     = kg
  )
)

cols_to_zero <- c("produced_new", "sold_new", "n_eggs", "N_eggs")
e[, (cols_to_zero) := lapply(.SD, function(x) ifelse(is.na(x), 0, x)),
  .SDcols = cols_to_zero]

# Exclusions
eggs <- e[, .(y4_hhid, productid, produced = produced_new, sold = sold_new,
              n_eggs, N_eggs, length)]
eggs <- ae[eggs, on = .(y4_hhid)]
eggs$mean  <- rowMeans(eggs[, c("current", "max_owned")], na.rm = TRUE)
eggs[, n_ea  := n_eggs / mean]
eggs[, n_ea  := adlab(n_ea, "Eggs per month per estimated n of poultry owned")]

# TIER 2: Literature-based egg requirement assumption.
eggs[, n_est := n_eggs / 45]
eggs[, n_est := adlab(n_est, "Est number of poultry required")]

excl_eggs <- eggs[, excl := fcase(
  sold > produced, "Implausible",
  n_est > mean,    "Insufficient animals"
)]
excl_eggs <- excl_eggs %>% select(y4_hhid, item = productid, excl)
write.csv(excl_eggs,
          here::here("data", "processed", "01", "impute", "excl_eggs.csv"),
          row.names = FALSE)

# Feed requirements for egg production
ef <- eggs[, .(y4_hhid, type, productid, produced, sold, N_eggs, length)]
ef <- f[ef,      on = c("type", "y4_hhid")]
ef <- chicken[ef, on = c("feed1", "type")]

mass_eggs <- upData(ef,
  # TIER 2: Literature-based egg feed requirement.
  need    = produced * 2.3,
  feed    = need * feed,
  grazed  = need * grazed,
  missing = produced - sold,
  labels = .q(
    need   = "Feed requirements in DM",
    feed   = "Quantity of feed consumed in DM",
    grazed = "Quantity grazed/scavenged in DM"
  ),
  drop = .q(feed1, need, N_eggs)
)

# TIER 1: Allocate egg production using the historical recall-based method.
# Historical source: Git commit f0df485, scripts/archive/04_Animal_products.Rmd,
# "Estimate egg consumption" chunk. Keep these assumptions visible for later review.
recall_eggs <- readRDS(here::here("data", "processed", "01", "impute", "recall.rds")) %>%
  dplyr::filter(itemcode == "eggs") %>%
  dplyr::mutate(
    # A reported non-consumption is zero weekly intake, so the population mean
    # fallback is used for these households below.
    quantity_kg = dplyr::if_else(consumed == "no", 0, quantity_kg)
  ) %>%
  dplyr::group_by(y4_hhid) %>%
  dplyr::summarise(
    recall_weekly_kg = sum(quantity_kg, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  dplyr::left_join(raw$hhsize, by = "y4_hhid")

# Mean weekly per-person egg consumption among households reporting positive
# egg consumption and known household size.
national_mean_ppwk <- recall_eggs %>%
  dplyr::inner_join(
    as.data.frame(mass_eggs) %>% dplyr::select(y4_hhid, length),
    by = "y4_hhid"
  ) %>%
  dplyr::filter(length > 0, recall_weekly_kg > 0, !is.na(hhsize)) %>%
  dplyr::summarise(mean_ppwk = mean(recall_weekly_kg / as.numeric(hhsize), na.rm = TRUE)) %>%
  dplyr::pull(mean_ppwk)

eggs_alloc <- as.data.frame(mass_eggs) %>%
  dplyr::left_join(recall_eggs, by = "y4_hhid") %>%
  dplyr::mutate(
    hhsize = as.numeric(hhsize),
    weeks_produced = length * 4.3,
    # Match the historical method: both household recall and the national
    # per-person mean are scaled to the household's egg-production period.
    recall_during_production_kg = recall_weekly_kg * weeks_produced,
    mean_during_production_kg = national_mean_ppwk * hhsize * weeks_produced
  )

allocate_egg_consumption <- function(recall_during_production_kg, missing, mean_during_production_kg) {
  if (is.na(missing)) {
    return(list(consumed = NA_real_, method = "not-allocated"))
  }

  # Port the original three-step rule, including its zero and boundary behavior.
  consumed <- if (!is.na(recall_during_production_kg) && recall_during_production_kg <= missing) {
    recall_during_production_kg
  } else {
    NA_real_
  }

  if (missing > 0 && !is.na(mean_during_production_kg) &&
      missing > mean_during_production_kg && (is.na(consumed) || consumed == 0)) {
    consumed <- mean_during_production_kg
    return(list(consumed = consumed, method = "mean-imputed"))
  }

  if ((is.na(consumed) || consumed == 0) && !is.na(mean_during_production_kg) &&
      missing < mean_during_production_kg) {
    consumed <- missing
    return(list(consumed = consumed, method = "capped-at-unallocated"))
  }

  if (is.na(consumed)) {
    return(list(consumed = NA_real_, method = "not-allocated"))
  }
  method <- if (consumed == 0) "zero-recall-or-boundary" else "recall-extrapolated"
  list(consumed = consumed, method = method)
}

egg_allocation <- purrr::pmap_dfr(
  eggs_alloc[, c("recall_during_production_kg", "missing", "mean_during_production_kg")],
  allocate_egg_consumption
)

mass_eggs <- eggs_alloc %>%
  dplyr::bind_cols(egg_allocation) %>%
  dplyr::mutate(
    unallocated = pmax(missing - consumed, 0)
  )

readr::write_csv(
  mass_eggs,
  here::here("data", "processed", "01", "impute", "egg_consumption_allocation.csv")
)

allocation_failures <- mass_eggs %>% dplyr::filter(is.na(consumed))
if (nrow(allocation_failures) > 0) {
  readr::write_csv(
    allocation_failures,
    here::here("data", "processed", "01", "impute", "egg_allocation_failures.csv")
  )
}

message("Egg consumption allocation methods:")
print(mass_eggs %>% dplyr::count(method, name = "households"))

saveRDS(mass_eggs, here::here("data", "processed", "01", "impute", "mass_eggs.rds"), compress = TRUE)

message("impute/animal_products.R: animal product estimates saved.")
