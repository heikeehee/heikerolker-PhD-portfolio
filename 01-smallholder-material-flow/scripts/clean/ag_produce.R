# =============================================================================
# clean/ag_produce.R
# PURPOSE: Clean agricultural produce / processed products survey section
# INPUT:   raw$ag_produce from 01_load_raw.R
# OUTPUT:  data/processed/01/clean/ag_produce.rds (base cleaned survey records)
# SECTION: ag_sec_10 — processed agricultural products and by-products
# =============================================================================


source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))

dir.create(here::here("data", "processed", "01", "clean"), showWarnings = FALSE, recursive = TRUE)

# =============================================================================
# SECTION 1: LOAD AND RENAME
# ag_sec_10: volumes of processed products, by-products, and sales
# =============================================================================

ag_sec_10  <- raw$ag_produce$ag_sec_10
ag_produce <- ag_sec_10 %>% clean_up()

ag_produce <- upData(ag_produce,
  rename = .q(
    zaocode    = cropid,
    ag10_02_3  = type,
    ag10_03    = product,
    ag10_04_1  = quant,
    ag10_04_2  = unit,
    ag10_05    = input,
    ag10_06    = sales,
    ag10_07_1  = sold,
    ag10_07_2  = unit_s,
    ag10_08    = input_s,
    ag10_12_1  = buyer1,
    ag10_12_2  = buyer2
  ),
  labels = .q(
    input   = "Input quantity before processing",
    product = "Name final product",
    quant   = "Quantity by/product",
    unit    = "Unit by/product",
    sales   = "Sales conducted",
    sold    = "Quantity sold",
    unit_s  = "Unit of sales",
    input_s = "Input for sales",
    buyer1  = "Primary buyer",
    buyer2  = "Second largest buyer"
  ),
)

saveRDS(ag_produce, here::here("data", "processed", "01",  "clean", "ag_produce.rds"),
        compress = TRUE)

message("clean/ag_produce.R: base survey records cleaned and saved.")
