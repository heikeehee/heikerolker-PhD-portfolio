# =============================================================================
# clean/crops.R
# PURPOSE: Clean crops and plots survey sections
# INPUT:   raw$crops from 01_load_raw.R
# OUTPUT:  data/processed/01/clean/plots.rds
#          data/processed/01/clean/crops.rds
#          data/processed/01/clean/trees.rds
#          data/processed/01/clean/plot_details.rds
# SECTION: ag_sec_2a/2b (plot roster), ag_sec_3a/3b (plot details),
#          ag_sec_4a/4b (crop harvest), ag_sec_6a/6b (tree harvest)
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))

# Ensure output directory exists
dir.create(here::here("data", "processed", "01", "clean"), showWarnings = FALSE, recursive = TRUE)

# =============================================================================
# SECTION 1: PLOTS (ag_sec_2a / ag_sec_2b)
# Plot roster — farmer area estimates and GPS measurements
# =============================================================================

ag_sec_2a <- raw$crops$ag_sec_2a  # long rainy season
ag_sec_2b <- raw$crops$ag_sec_2b  # short rainy season

# Prepare each season for binding
long <- ag_sec_2a %>%
  setDT() %>%
  add_column(season = "long")

short <- ag_sec_2b %>%
  setDT() %>%
  add_column(season = "short")

# Align column names (short mirrors long structure after this)
colnames(short) <- colnames(long)

# Preserve labels for re-attachment after clean_up() strips them
labs <- lapply(short, attr, "label")
labs <- unlist(labs, use.names = TRUE)

# Bind and apply standard cleaning (strips labels, lowercases factors, etc.)
plots <- long %>%
  bind_rows(short) %>%
  clean_up()

plots <- zap_labels(plots)
label(plots) <- as.list(labs[match(names(plots), names(labs))])

# Rename and derive variables
plots <- upData(plots,
  rename = .q(
    ag2a_04 = area,
    ag2a_05 = plotnum_old,
    ag2a_07 = measured,
    ag2a_09 = gps_area,
    ag2a_10 = weather
  ),
  # Acres-to-hectares conversion — factor 0.40468564224
  # Source: standard international conversion; not codebook-specified.
  # Review if LSMS documentation uses a different factor.
  area_new     = area * 0.40468564224,
  gps_area_new = gps_area * 0.40468564224,

  labels = .q(
    area         = 'Farmers area estimate (acres)',
    area_new     = 'Farmers area estimate (ha)',
    gps_area_new = 'GPS area (ha)',
    season       = 'Harvesting season'
  ),
  units = .q(
    area         = acres,
    area_new     = ha,
    gps_area_new = ha
  ),
  # Drop confidential or uninformative variables
  drop = .q(plotname, ag2a_06_1, ag2a_06_2, ag2a_06_3, ag2a_06_4)
)

saveRDS(plots, here::here("data", "processed", "01", "clean", "plots.rds"), compress = TRUE)

# =============================================================================
# SECTION 2: CROPS (ag_sec_4a / ag_sec_4b)
# Annual crop harvest quantities, pre-harvest losses, area harvested
# =============================================================================

ag_sec_4a <- raw$crops$ag_sec_4a  # long rainy season
ag_sec_4b <- raw$crops$ag_sec_4b  # short rainy season

long  <- prep(ag_sec_4a, season = "long")
short <- ag_sec_4b %>%
  prep("short") %>%
  strip_colnames("4b", "4a")

labs  <- prep_labs(short)
crops <- bind_dt(long, short)

setnames(crops, "zaocode", "cropid")
crops <- clean_names(crops, crops_list, "cropid")

label(crops) <- as.list(labs[match(names(crops), names(labs))])

crops <- upData(crops,
  rename = .q(
    ag4a_17 = preharvest_losses,
    ag4a_18 = loss_cause,
    ag4a_19 = harvested,
    ag4a_20 = noharvest_cause,
    ag4a_21 = area_harvested,
    ag4a_22 = lessharvest,
    ag4a_23 = lessharvest_cause,
    ag4a_24_1 = begin_harvest,
    ag4a_24_2 = end_harvest,
    ag4a_25 = finished,
    ag4a_27 = harvest_remain,
    ag4a_28 = quant_harvest,
    ag4a_29 = value
  ),
  # Proportion of plot planted with crop (fractional)
  area_planted = case_when(
    ag4a_02 == "1/4" ~ 0.25,
    ag4a_02 == "1/2" ~ 0.5,
    ag4a_02 == "3/4" ~ 0.75,
    ag4a_01 == "yes" ~ 1
  ),

  # Replace NA with structural 0 where no harvest occurred
  # EXCLUSION E01: harvest values set to 0 when harvested == "no"
  # Type: structural zero | missing data — FLAG
  # Profiled in: 05_exclusions_audit.R
  harvest_remain    = ifelse(finished == "yes", 0, harvest_remain),
  area_harvested    = ifelse(harvested == "no", 0, area_harvested),
  harvest_remain    = ifelse(harvested == "no", 0, harvest_remain),
  quant_harvest     = ifelse(harvested == "no", 0, quant_harvest),

  # Acres-to-hectares — same factor as plots. Not codebook-specified.
  area_harvested_new = area_harvested * 0.40468564224,

  labels = .q(
    area_harvested     = 'Estimate of area harvested (acres)',
    area_harvested_new = 'Estimate of area harvested converted (ha)',
    type               = 'Food group',
    area_planted       = "Estimate of proportion planted",
    harvest_remain     = "Fraction of crop remaining to be harvested"
  ),
  units = .q(
    area_harvested     = acres,
    area_harvested_new = ha,
    frac_remain        = percentage,
    quant_harvest      = kg,
    value              = 'T shilling',
    area_planted       = percentage
  ),
  drop = .q(plotname, ag4a_01, ag4a_02)
)

saveRDS(crops, here::here("data", "processed", "01", "clean", "crops.rds"), compress = TRUE)

# =============================================================================
# SECTION 3: TREE CROPS (ag_sec_6a / ag_sec_6b)
# Fruit and permanent crop harvest quantities
# =============================================================================

ag_sec_6a <- raw$crops$ag_sec_6a  # fruit trees
ag_sec_6b <- raw$crops$ag_sec_6b  # permanent crops

fruit <- prep(ag_sec_6a, season = "fruit")
perm  <- ag_sec_6b %>%
  prep("permanent") %>%
  strip_colnames("6b", "6a")

labs  <- prep_labs(perm)
trees <- fruit %>% bind_dt(perm)

setnames(trees, "zaocode", "cropid")
trees <- trees %>% clean_names(list = crops_list, "cropid")

label(trees) <- as.list(labs[match(names(trees), names(labs))])

trees <- upData(trees,
  rename = .q(
    ag6a_02 = ntrees,
    ag6a_04 = newtrees,
    ag6a_09 = harvest,
    ag6a_10 = pre_lost,
    ag6a_11 = loss_cause
  ),
  labels = .q(
    ntrees   = "Number of trees on plot",
    newtrees = "Number of new trees planted in past 12 months",
    harvest  = "Quantity harvested"
  ),
  units = .q(
    harvest = kg
  )
)

saveRDS(trees, here::here("data", "processed", "01", "clean", "trees.rds"), compress = TRUE)

# =============================================================================
# SECTION 4: PLOT DETAILS (ag_sec_3a / ag_sec_3b)
# Soil quality, irrigation, water source — used in impute/yield_gap.R
# This is the *cleaning* part of 01b_Yield_gap.Rmd; imputation is in impute/
# =============================================================================

ag_sec_3a <- raw$crops$ag_sec_3a  # long rainy season
ag_sec_3b <- raw$crops$ag_sec_3b  # short rainy season

long <- ag_sec_3a %>%
  setDT() %>%
  add_column(season = "long") %>%
  select(occ, y4_hhid, plotnum, season,
    main_crop  = ag3a_07_2, soil = ag3a_10, soilqual = ag3a_11,
    soiltest   = ag3a_12,   erosion = ag3a_13,
    irrigated  = ag3a_18,   irrigation = ag3a_19,
    water      = ag3a_20,   watersource = ag3a_21)

short <- ag_sec_3b %>%
  setDT() %>%
  add_column(season = "short") %>%
  # EXCLUSION E03: ag3b_01b == 2 filters short-season plots
  # Type: unclear — FLAG (confirm codebook meaning before stage 3)
  # Profiled in: 05_exclusions_audit.R
  filter(ag3b_01b == 2) %>%
  select(!ag3b_01b) %>%
  select(occ, y4_hhid, plotnum, season,
    main_crop  = ag3b_07_2, soil = ag3b_10, soilqual = ag3b_11,
    soiltest   = ag3b_12,   erosion = ag3b_13,
    irrigated  = ag3b_18,   irrigation = ag3b_19,
    water      = ag3b_20,   watersource = ag3b_21)

colnames(short) <- colnames(long)

labs       <- lapply(short, attr, "label")
labs       <- unlist(labs, use.names = TRUE)

plots_full <- long %>% # lists all plots cultivated in long and short season, includes duplication if cultivated all year long
  bind_rows(short) %>%
  clean_up()

plots_full <- zap_labels(plots_full)
label(plots_full) <- as.list(labs[match(names(plots_full), names(labs))])

saveRDS(plots_full, here::here("data", "processed", "01", "clean", "plot_details.rds"),
        compress = TRUE)

message("clean/crops.R: all crop/plot outputs saved.")
