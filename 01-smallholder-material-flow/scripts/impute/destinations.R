# TIER 1–2: Reconcile disposition records, aggregate flows, and estimate crop residues.
source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))
dir.create(here::here("data", "processed", "01", "impute"), showWarnings = FALSE, recursive = TRUE)
crop_disp <- readRDS(here::here("data", "processed", "01", "clean", "crop_disp.rds"))
tree_disp <- readRDS(here::here("data", "processed", "01", "clean", "tree_disp.rds"))
# TIER 1: documented record-specific correction to reported consumption.
crop_disp[y4_hhid == "8659-001" & cropid == "maize", consumed := 480]
saveRDS(crop_disp, here::here("data", "processed", "01", "impute", "crop_disp.rds"), compress = TRUE)
# =============================================================================
# SECTION 3: MERGE PRODUCTION WITH DISPOSITION
# ⚠️ CROSS-SECTION DEPENDENCY
# This script uses pc and pt from impute/crops.R.
# The aggregation remains here because it also feeds the exclusion and residue estimates.
# =============================================================================

pc <- readRDS(here::here("data", "processed", "01", "impute", "pc.rds"))
pt <- readRDS(here::here("data", "processed", "01", "impute", "pt.rds"))

# --- Crops ---
pn_crops <- pc %>%
  select(y4_hhid, plotnum, cropid) %>%
  count(y4_hhid, cropid) %>%
  dplyr::rename(nplots = n)

pm_crops <- pc %>%
  group_by(y4_hhid, cropid) %>%
  summarise(mismatch = sum(mismatch), .groups = "drop") %>%
  setDT()

pn_crops <- merge(pn_crops, pm_crops, by = c("y4_hhid", "cropid"), all = TRUE)

chh <- pc[, .(
  harvest          = sum(quant_harvest),
  quant_unharvested = sum(quant_unharvested),
  total_harvest    = sum(total_harvest),
  area_planted     = sum(area_planted_new)
), by = .(y4_hhid, type, cropid)]

chh[, yield := total_harvest / area_planted]
chh <- merge(chh, pn_crops, by = c("y4_hhid", "cropid"), all = TRUE)

cd <- copy(crop_disp)
cd <- cd[, .(y4_hhid, type, cropid,
             sold, stored, losses, consumed, seed, payment, gifts, feed, residue)]
cd <- cd[, lapply(.SD, sm), .SDcols = is.numeric, by = .(y4_hhid, type, cropid)]

crops_merged <- merge(chh, cd, by = c("y4_hhid", "type", "cropid"), all = TRUE)

# Convert losses from fraction to kg
crops_merged <- upData(crops_merged,
  losses = losses * harvest,
  labels = .q(
    sold     = "Quantity sold", stored   = "Quantity of item in storage",
    consumed = "Quantity of item consumed", seed = "Quantity stored for seed",
    payment  = "Quantity of item given as payment", gifts = "Quantity of item given as gifts",
    feed     = "Quantity of item used as animal feed", losses  = "Quantity lost ph",
    residue  = "Quantity residue sold", harvest = "Annual quantity harvested",
    nplots   = "Number of plots crop planted on"
  ),
  units = .q(
    sold = kg, stored = kg, consumed = kg, losses = kg,
    seed = kg, payment = kg, gifts = kg, feed = kg, residue = kg
  ),
  drop = .q(area_planted, total_harvest, nplots, mismatch)
)

crops_merged[, smd := sold + stored + losses + consumed + payment + gifts + feed]
crops_merged[, smd := adlab(smd, "Sum of all disposition")]

saveRDS(crops_merged, here::here("data", "processed", "01", "impute", "mass_crops.rds"),
        compress = TRUE)

# Exclusion flags: crops
crops_excl <- copy(crops_merged)
top2_fn    <- function(x) quantile(x, probs = 0.99, na.rm = TRUE)
crops_excl[, top := top2_fn(yield), by = cropid]

cropnums   <- crops_excl %>% group_by(cropid) %>% summarise(nums = n()) %>% setDT()
crops_excl <- cropnums[crops_excl, on = .(cropid)]
crops_excl[, yield := as.numeric(yield)]
crops_excl[, diff  := harvest - smd]
crops_excl[, diffp := diff * 100 / harvest]

crops_excl <- crops_excl[, excl := fcase(
  is.na(sold),         "Data missing",
  is.na(yield),        "Data missing",
  # EXCLUSION E09: ±30% tolerance on disposition vs harvest
  # Type: unclear — FLAG (threshold not codebook-derived)
  # Profiled in: 05_exclusions_audit.R
  smd > harvest * 1.3, "Harvest insufficient",
  smd < harvest * 0.7, "Harvest unaccounted"
)]

ex_crops <- crops_excl %>%
  clear.labels() %>%
  filter(is.na(excl)) %>%
  filter_at(vars(sold:residue), any_vars(. > harvest * 1.2)) %>%
  mutate(excl = "Data inconsistent")

crops_excl    <- crops_excl[!ex_crops, on = .(y4_hhid, cropid)]
crops_excl    <- clear.labels(crops_excl)
excl_crops    <- bind_rows(crops_excl, ex_crops) %>% select(y4_hhid, item = cropid, excl)
write.csv(excl_crops, here::here("data", "processed", "01", "impute", "excl_crops.csv"),
          row.names = FALSE)

# --- Trees ---
pn_trees <- pt %>%
  select(y4_hhid, plotnum, cropid) %>%
  count(y4_hhid, cropid) %>%
  dplyr::rename(nplots = n)

thh <- pt[, .(harvest = sum(harvest), ntrees = sum(ntrees)),
          by = .(y4_hhid, type, cropid)]
thh[, yield := harvest / ntrees]
thh <- merge(thh, pn_trees, by = c("y4_hhid", "cropid"), all = TRUE)

td <- copy(tree_disp)
td <- td[, .(y4_hhid, type, cropid,
             sold, stored, losses, consumed, seed, payment, gifts, feed)]
td <- td[, lapply(.SD, sm), .SDcols = is.numeric, by = .(y4_hhid, type, cropid)]

trees_merged <- merge(thh, td, by = c("y4_hhid", "type", "cropid"), all = TRUE)
trees_merged <- upData(trees_merged,
  losses = losses * harvest,
  labels = .q(
    sold = "Quantity sold", stored = "Quantity of item in storage",
    consumed = "Quantity of item consumed", seed = "Quantity stored for seed",
    payment = "Quantity of item given as payment", gifts = "Quantity of item given as gifts",
    feed = "Quantity of item used as animal feed", losses = "Quantity lost ph",
    harvest = "Annual quantity harvested", yield = "Yield (kg) per tree"
  ),
  units = .q(
    sold = kg, stored = kg, consumed = kg, losses = kg,
    seed = kg, payment = kg, gifts = kg, feed = kg
  )
)

trees_merged[, smd := sold + stored + losses + consumed + payment + gifts + feed]
trees_merged[, smd := adlab(smd, "Sum of all disposition")]

saveRDS(trees_merged, here::here("data", "processed", "01", "impute", "mass_trees.rds"),
        compress = TRUE)

# Exclusion flags: trees
trees_excl <- copy(trees_merged)
trees_excl[, top := top2_fn(yield), by = cropid]
trees_excl[, `:=` (harvest = as.numeric(harvest), ntrees = as.numeric(ntrees))]

trees_excl <- trees_excl[, excl := fcase(
  is.na(sold),            "Incomplete",
  is.na(yield),           "Incomplete",
  ntrees == 0 & harvest > 0, "Non-match",
  smd > harvest * 1.3,    "Harvest insufficient",
  smd < harvest * 0.7,    "Harvest unaccounted"
)]

ex_trees   <- trees_excl %>%
  clear.labels() %>%
  filter(is.na(excl)) %>%
  filter_at(vars(sold:feed), any_vars(. > harvest * 1.2)) %>%
  mutate(excl = "Data inconsistent")

trees_excl <- trees_excl[!ex_trees, on = .(y4_hhid, cropid)]
excl_trees <- trees_excl %>% clear.labels() %>% bind_rows(ex_trees) %>%
  select(y4_hhid, item = cropid, excl)
write.csv(excl_trees, here::here("data", "processed", "01", "impute", "excl_trees.csv"),
          row.names = FALSE)

# --- Combine crops + trees ---
ct <- crops_merged[, .(y4_hhid, type, cropid, harvest, sold, stored, seed, losses,
                       consumed, payment, gifts, feed, residue, smd)]
tc <- trees_merged[, .(y4_hhid, type, cropid, harvest, sold, stored, seed, losses,
                       consumed, payment, gifts, feed, smd)]
tc[, residue := NA]

tc <- upData(tc,
  harvest = as.integer(harvest),
  residue = as.integer(residue),
  labels  = .q(residue = "Quantity residue sold", harvest = "Annual quantity harvested"),
  units   = .q(residue = kg, harvest = kg)
)

allcrops <- rbindlist(list(ct, tc), fill = TRUE)
saveRDS(allcrops, here::here("data", "processed", "01", "impute", "mass_allcrops.rds"),
        compress = TRUE)

message("clean/destinations.R: base disposition records cleaned and saved.")

# =============================================================================
# SECTION 4: CROP RESIDUE ESTIMATION (from 06a_Residue.Rmd)
# Uses RPR ratios from FAOSTAT and crop name mapping
# ⚠️ CROSS-SECTION DEPENDENCY
# This script uses mass_crops.rds produced earlier in Section 3 of this script.
# The aggregation remains here because it also feeds the exclusion and residue estimates.
# =============================================================================

# Load inputs (from clean/ and reference data loaded in 01_load_raw.R)
residue  <- readRDS(here::here("data", "processed", "01", "impute", "crop_disp.rds")) %>%
  select(y4_hhid, cropid, residue_use, residue, value_residue) %>%
  as.data.table()

prod <- readRDS(here::here("data", "processed", "01", "impute", "pc.rds")) %>%
  select(cropid, y4_hhid, type, harvest = quant_harvest, total_harvest, quant_unharvested) %>%
  as.data.table()

# Join residue info to production
res_hh <- prod[residue, on = .(y4_hhid, cropid)]

# 🚩 FLAG EXCLUSION: Crops reporting "crop produces no residue" dropped.
# No-residue a survey category but can be erroneous or implausible
# Profile count in 05_exclusions_audit.R.
res_hh <- res_hh[residue_use != "crop produces no  residue"]

# Match to FAOSTAT RPR and DM ratios via crop name mapping
rpr_ref <- raw$ref$rpr %>%
  filter(AreaName == "Tanzania, United Rep. of")

cropmap    <- raw$ref$cropmap
res_hh_matched <- cropmap[res_hh, on = .(cropid)]
res_full       <- rpr_ref[res_hh_matched, on = .(Item)]

# Residue sold is recorded in DM
res_full[, residue_sold_DM := residue / Dry_matter]

# Estimate residue flows
# TIER 2: FAOSTAT-based residue estimation.
res_full[, `:=` (
  Residues_DM     = harvest * Dry_matter * RPR * UsedRes,                           # main estimate (DM)
  Residues_wet    = harvest * RPR * UsedRes,                                        # wet weight
  Residues_DM_alt = (harvest + quant_unharvested) * Dry_matter * RPR * UsedRes      # incl. unharvested
)]

# Output table
res_out <- res_full[, .(y4_hhid, cropid, type, harvest, Dry_matter, residue_use,
                        residue, Residues_DM, Residues_DM_alt, Residues_wet)]

# Mark residue allocated to animals
res_out[, grazing_res := ifelse(
  residue_use %in% c("for grazing own animals", "feeding own animals", "residue was left in field"),
  Residues_DM, 0
)]

saveRDS(res_out,  here::here("data", "processed", "01", "impute", "mass_residue.rds"),
        compress = TRUE)
readr::write_csv(res_out, here::here("data", "processed", "01", "impute", "mass_residue.csv"))

message("impute/destinations.R: destination correction and residue estimates saved.")
