# =============================================================================
# clean/destinations.R
# PURPOSE: Clean crop and tree product disposition survey sections
# INPUT:   raw$destinations from 01_load_raw.R
#          raw$ref$rpr, raw$ref$cropmap (via 01_load_raw.R)
#          impute/pc.rds, impute/pt.rds (from impute/crops.R)
# OUTPUT:  data/processed/01/clean/crop_disp.rds, tree_disp.rds
#          data/processed/01/clean/mass_crops.rds, mass_trees.rds, mass_allcrops.rds
#          data/processed/01/clean/excl_crops.csv, excl_trees.csv
# SECTION: ag_sec_5a/5b (crop disposition), ag_sec_7a/7b (tree disposition)
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))

dir.create(here::here("data", "processed", "01", "clean"), showWarnings = FALSE, recursive = TRUE)

# =============================================================================
# SECTION 1: CROP DISPOSITION (ag_sec_5a / ag_sec_5b)
# =============================================================================

ag_sec_5a <- raw$destinations$ag_sec_5a  # long rainy season
ag_sec_5b <- raw$destinations$ag_sec_5b  # short rainy season

long  <- prep(ag_sec_5a, season = "long")
short <- ag_sec_5b %>%
  prep("short") %>%
  strip_colnames("5b", "5a")

labs <- prep_labs(short)
disp <- long %>% bind_dt(short)

setnames(disp, "zaocode", "cropid")
disp <- disp %>% clean_names(list = crops_list, "cropid")

label(disp) <- as.list(labs[match(names(disp), names(labs))])

crop_disp <- upData(disp,
  rename = .q(
    ag5a_01  = sale,
    ag5a_02  = sold,
    ag5a_03  = value_sale,
    ag5a_04  = b1,
    ag5a_05  = soldb1,
    ag5a_06  = value_b1,
    ag5a_08  = n_int1,
    ag5a_11  = b2,
    ag5a_12  = soldb2,
    ag5a_13  = value_b2,
    ag5a_15  = n_int2,
    ag5a_23  = storage,
    ag5a_24  = stored,
    ag5a_28  = storage_purpose,
    ag5a_29  = lost,
    ag5a_30  = loss_cause,
    ag5a_32  = value_losses,
    ag5a_32a = consumed,
    ag5a_32b = seed,
    ag5a_32c = payment,
    ag5a_32d = gifts,
    ag5a_32e = feed,
    ag5a_33  = residue_use,
    ag5a_34  = residue,
    ag5a_35  = value_residue
  ),

  # Convert losses from percentage to fraction
  losses = ag5a_31 / 10,

  # Replace NA with structural 0 where gateway question was "no"
  # EXCLUSION E08: zeros applied where sale/storage/loss gateway == "no"
  # Type: structural zero | missing data — FLAG
  # Profiled in: 05_exclusions_audit.R
  sold    = ifelse(sale    == "no", 0, sold),
  soldb1  = ifelse(sale    == "no", 0, soldb1),
  soldb2  = ifelse(sale    == "no", 0, soldb2),
  stored  = ifelse(storage == "no", 0, stored),
  losses  = ifelse(lost    == "no", 0, losses),

  labels = .q(
    sale            = "Item was sold",
    sold            = "Quantity sold",
    soldb1          = "Quantity sold to main buyer",
    soldb2          = "Quantity sold to second largest buyer",
    storage         = "Item is being stored",
    stored          = "Quantity of item in storage",
    losses          = "Proportion of harvest lost post-harvest",
    loss_cause      = "Cause of ph losses",
    consumed        = "Quantity of item consumed",
    seed            = "Quantity stored for seed",
    payment         = "Quantity of item given as payment",
    gifts           = "Quantity of item given as gifts",
    feed            = "Quantity of item used as animal feed",
    residue         = "Quantity of residue sold"
  ),
  units = .q(
    sold       = kg, value_sales = `T shilling`,
    soldb1     = kg, value_b1    = `T shilling`,
    soldb2     = kg, value_b2    = `T shilling`,
    stored     = kg, losses      = percentage,
    consumed   = kg, seed        = kg,
    payment    = kg, gifts       = kg,
    feed       = kg, residue     = kg,
    value_residue = `T shilling`
  )
)


saveRDS(crop_disp,
        here::here("data", "processed", "01", "clean", "crop_disp.rds"),
        compress = TRUE)

# =============================================================================
# SECTION 2: TREE DISPOSITION (ag_sec_7a / ag_sec_7b)
# =============================================================================

ag_sec_7a <- raw$destinations$ag_sec_7a  # fruit trees
ag_sec_7b <- raw$destinations$ag_sec_7b  # permanent crops

fruit <- prep(ag_sec_7a, season = "fruit")
perm  <- ag_sec_7b %>%
  prep("permanent") %>%
  strip_colnames("7b", "7a")

labs <- prep_labs(perm)
disp <- fruit %>% bind_dt(perm)

setnames(disp, "zaocode", "cropid")
disp <- disp %>% clean_names(list = crops_list, "cropid")

label(disp) <- as.list(labs[match(names(disp), names(labs))])

tree_disp <- upData(disp,
  rename = .q(
    ag7a_02 = sale,
    ag7a_03 = sold,
    ag7a_04 = value_sale,
    ag7a_07_1 = b1,
    ag7a_07_2 = b2,
    ag7a_08 = storage,
    ag7a_09 = stored,
    ag7a_13 = lost,
    ag7a_14 = loss_cause,
    ag7a_16 = value_losses,
    ag7a_17 = consumed,
    ag7a_18 = seed,
    ag7a_19 = payment,
    ag7a_20 = gifts,
    ag7a_21 = feed
  ),
  losses  = ag7a_15 / 10,
  sold    = ifelse(sale    == "no", 0, sold),
  stored  = ifelse(storage == "no", 0, stored),
  losses  = ifelse(lost    == "no", 0, losses),
  labels = .q(
    sale        = "Item was sold",
    sold        = "Quantity sold",
    b1          = "Buyer 1",
    b2          = "Buyer 2",
    storage     = "Item is being stored",
    stored      = "Quantity of item in storage",
    losses      = "Proportion of harvest lost post-harvest",
    loss_cause  = "Cause of ph losses",
    consumed    = "Quantity of item consumed",
    seed        = "Quantity stored for seed",
    payment     = "Quantity of item given as payment",
    gifts       = "Quantity of item given as gifts",
    feed        = "Quantity of item used as animal feed"
  ),
  units = .q(
    sold       = kg, value_sale    = `T Shilling`,
    stored     = kg, consumed      = kg,
    losses     = percentage,
    seed       = kg, payment       = kg,
    gifts      = kg, feed          = kg
  )
)

saveRDS(tree_disp,
        here::here("data", "processed", "01", "clean", "tree_disp.rds"),
        compress = TRUE)

message("clean/destinations.R: base crop and tree dispositions cleaned and saved.")
