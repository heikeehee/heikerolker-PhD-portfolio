# TIER 1: Survey-backed area reconciliation and derived crop/tree quantities.
source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))
dir.create(here::here("data", "processed", "01", "impute"), showWarnings = FALSE, recursive = TRUE)
plots <- readRDS(here::here("data", "processed", "01", "clean", "plots.rds"))
crops <- readRDS(here::here("data", "processed", "01", "clean", "crops.rds"))
trees <- readRDS(here::here("data", "processed", "01", "clean", "trees.rds"))
plots$gps_area_new[plots$gps_area == 0] <- NA_real_
# --------------------------------------------------------------------------
# Derived: composite plot size (GPS preferred over farmer estimate)
# --------------------------------------------------------------------------
p <- plots[, .(y4_hhid, plotnum, area_new, gps_area_new)]

# TIER 1: prefer valid GPS area; fall back to farmer-reported area.
p[, plotsize := ifelse(gps_area_new != 0, gps_area_new, area_new)]
p[, plotsize := ifelse(is.na(gps_area_new), area_new, plotsize)]
p[, plotsize := adlab(plotsize, "Reconciled plotsize (ha)")]

# --------------------------------------------------------------------------
# Plot statistics: total land per household
# --------------------------------------------------------------------------
pn <- p %>%
  select(y4_hhid, plotnum) %>%
  count(y4_hhid) %>%
  dplyr::rename(nplots = n)

phh <- p %>%
  select(y4_hhid, plotnum, plotsize, area_new, gps_area_new) %>%
  unique()

phh[, land     := sum(plotsize, na.rm = TRUE), by = "y4_hhid"]
phh[, land_gps := sum(gps_area_new, na.rm = TRUE), by = "y4_hhid"]
phh[, land     := adlab(land, "Sum of reconciled plotsizes (ha)")]
phh[, land_gps := adlab(land_gps, "Sum of gps plotsizes where available (ha)")]

phh <- phh %>% select(y4_hhid, land, land_gps) %>% unique()
phh <- phh[pn, on = "y4_hhid"]

saveRDS(phh, here::here("data", "processed", "01", "impute", "plots_stats.rds"), compress = TRUE)

# --------------------------------------------------------------------------
# Merge crops with plots to get per-crop area and yield
# --------------------------------------------------------------------------
crops_sub <- crops[, .(y4_hhid, plotnum, type, cropid,
  preharvest_losses, loss_cause,
  harvested, lessharvest, harvest_remain, quant_harvest,
  area_planted, area_harvested_new)]

# Left-inner join: all crop records, matched to plot sizes where available
pc <- p[crops_sub, on = c("y4_hhid", "plotnum")]

# Area planted as a fraction → convert to ha using composite plotsize
pc[, area_planted_new := area_planted * plotsize]

# Alternative area harvested: farmers estimate scaled by GPS/farmer ratio
# TIER 1: reconcile harvested area with the GPS/farmer area ratio.
pc[, area_harvested_alt := area_harvested_new / area_new * plotsize]

# Where harvest == all planted and no crops remain, area_harvested = area_planted
pc[, area_harvested_final := ifelse(lessharvest == "no" & is.na(harvest_remain),
                                    area_planted_new, NA)]
pc[, area_harvested_com   := ifelse(lessharvest == "no" & is.na(harvest_remain),
                                    area_planted_new, area_harvested_alt)]

# EXCLUSION E02: 2 records where area_planted is NA — replaced with area_harvested_new
# Type: missing data
# Profiled in: 05_exclusions_audit.R
pc[, area_planted_new := ifelse(is.na(area_planted), area_harvested_new, area_planted_new)]

# Percentage of harvest still outstanding
# ifelse avoids NaN when both harvest_remain == 0 and quant_harvest == 0
pc[, quant_unharvested := ifelse(
  harvest_remain == 0 & quant_harvest == 0, 0,
  harvest_remain * 100 / quant_harvest
)]

# 🚩 FLAG ASSUMPTION: total_harvest = harvest_remain + quant_harvest.
# Assumes remaining harvest will be fully collected — may overestimate if crop
# is later abandoned or lost.
pc[, total_harvest := harvest_remain + quant_harvest]

pc[, area_remain := area_planted_new - area_harvested_new]

# Flag mismatches (area harvested > plotsize)
pc[, mismatch := ifelse(area_harvested_com > plotsize, 1, 0)]

pc <- upData(pc,
  labels = .q(
    plotsize            = "Composite plotsize with gps where available",
    area_planted_new    = "Estimate of area planted (ha)",
    area_harvested_final = "Area harvested based on gps measure",
    area_harvested_alt  = "Area harvested based on proportional estimate",
    area_harvested_com  = "Area based on gps & proportional estimate",
    quant_unharvested   = "Imputed quantity of crop unharvested",
    total_harvest       = "Estimate of total harvest including remaining",
    area_remain         = "Area planted but not (yet) harvested",
    mismatch            = "Plotsize smaller than area harvested"
  ),
  units = .q(
    plotsize         = ha,
    area_planted_new = ha,
    quant_unharvested = kg,
    total_harvest    = kg,
    area_remain      = ha,
    area_harvested_com = ha
  )
)

# Mark missing harvest quantities as mismatch for downstream exclusion
pc[, mismatch := ifelse(is.na(quant_harvest), 1, mismatch)]

saveRDS(pc, here::here("data", "processed", "01", "impute", "pc.rds"), compress = TRUE)

# --------------------------------------------------------------------------
# Pre-harvest losses (crops) — separate file for audit use
# --------------------------------------------------------------------------
crops_prelost <- crops %>%
  select(y4_hhid, cropid, type, plotnum, preharvest_losses, loss_cause)

saveRDS(crops_prelost, here::here("data", "processed", "01", "impute", "crops_prelost.rds"),
        compress = TRUE)

# Merge trees with plots
trees_sub <- trees[, .(y4_hhid, plotnum, type, cropid, ntrees, harvest, pre_lost, loss_cause)]
pt <- p[trees_sub, on = c("y4_hhid", "plotnum")]
pt[, .q(area_new, gps_area_new) := NULL]

saveRDS(pt, here::here("data", "processed", "01", "impute", "pt.rds"), compress = TRUE)

# --------------------------------------------------------------------------
# Pre-harvest losses: bind crops and trees
# --------------------------------------------------------------------------
cph <- pc[, .(y4_hhid, type, cropid, plotnum, pre_lost = preharvest_losses, loss_cause)]
tph <- pt[, .(y4_hhid, type, cropid, plotnum, pre_lost, loss_cause)]

prelost <- rbindlist(list(cph, tph), fill = TRUE)
prelost[, pre_lost   := as.factor(pre_lost)]
prelost[, loss_cause := as.factor(loss_cause)]

saveRDS(prelost, here::here("data", "processed", "01", "impute", "prelost.rds"), compress = TRUE)

