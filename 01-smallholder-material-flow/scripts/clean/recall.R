# =============================================================================
# clean/recall.R
# PURPOSE: Clean household 7-day food consumption recall survey section
# INPUT:   raw$recall from 01_load_raw.R
# OUTPUT:  data/processed/clean/recall.rds
# SECTION: hh_sec_j1 — household Section J1 (food consumption recall)
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))

dir.create(here::here("data", "processed", "01", "clean"), showWarnings = FALSE, recursive = TRUE)

# =============================================================================
# LOAD AND RENAME
# =============================================================================

recall <- raw$recall$hh_sec_j1

recall <- recall %>%
  clean_up() %>%
  dplyr::rename(
    consumed   = hh_j01,
    quantity   = hh_j02_2,  unit       = hh_j02_1,
    purchases  = hh_j03_2,  u_bought   = hh_j03_1,
    value      = hh_j04,    source     = hh_j04_1,
    production = hh_j05_2,  u_produced = hh_j05_1,
    gifts      = hh_j06_2,  u_gifts    = hh_j06_1
  ) %>%
  dplyr::mutate(across(c(unit, u_bought, u_produced, u_gifts), as.character))


saveRDS(recall, here::here("data", "processed", "01", "clean", "recall.rds"), compress = TRUE)
message("clean/recall.R: base recall records cleaned and saved.")
