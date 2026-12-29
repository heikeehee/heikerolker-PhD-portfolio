# TIER 2: Convert reported recall quantities to kilograms with reference factors.
source(here::here("01-smallholder-material-flow", "scripts", "packages.R"))
source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))
dir.create(
  here::here("data", "processed", "01", "impute"),
  showWarnings = FALSE,
  recursive = TRUE
)
recall <- readRDS(here::here("data", "processed", "01", "clean", "recall.rds"))
# =============================================================================
# CONSTANTS
# =============================================================================

KG_PER_GRAM <- 0.001

# =============================================================================
# CONVERSION REFERENCE TABLE
# Maps (itemcode, unit) → conversion factor to kg
# Sources: product-specific densities from literature (see inline comments)
# =============================================================================

# TIER 2 ASSUMPTION: All conversion factors below are assumed from literature or
# standard density references, NOT from the LSMS codebook directly.
# Most conversion factors are derived from a US conversion website
food_conv <- tibble::tribble(
  ~unit        , ~itemcode                                                , ~conv  ,
  "litre"      , "fresh milk"                                             , 1.08   ,
  "pieces"     , "eggs"                                                   , 0.0408 , # average weight TZA
  "litre"      , "milk products (like cream, cheese, yoghurt etc)"        , 1.01   ,
  "litre"      , "cooking oil"                                            , 0.9    ,
  "litre"      , "bottled/canned soft drinks (soda, juice, water)"        , 1      ,
  "litre"      , "bottled beer"                                           , 1      ,
  "litre"      , "local brews"                                            , 1      ,
  "litre"      , "honey, syrups, jams, marmalade, jellies, canned fruits" , 1.43   ,
  "litre"      , "buns, cakes and biscuits"                               , 0.02   ,
  "pieces"     , "bread"                                                  , 0.5    ,
  "pieces"     , "coconuts (mature/immature)"                             , 0.8    ,
  "pieces"     , "sweets"                                                 , 0.05   ,
  "millilitre" , "cooking oil"                                            , 0.001  ,
  "millilitre" , "fresh milk"                                             , 0.001  ,
  "millilitre" , "milk products (like cream, cheese, yoghurt etc)"        , 0.001  ,
  "millilitre" , "bottled/canned soft drinks (soda, juice, water)"        , 0.001  ,
  "millilitre" , "honey, syrups, jams, marmalade, jellies, canned fruits" , 0.001  ,
  "millilitre" , "wine and spirits"                                       , 0.001  ,
  "millilitre" , "bottled beer"                                           , 0.001  ,
  "millilitre" , "local brews"                                            , 0.001  ,
  "millilitre" , "prepared tea, coffee"                                   , 0.001  ,
  "millilitre" , "peas, beans, lentils and other pulses"                  , 0.001  ,
  "pieces"     , "bottled/canned soft drinks (soda, juice, water)"        , 0.355  ,
  "litre"      , "butter, margarine, ghee and other fat products"         , 0.959  ,
  "litre"      , "sweet potatoes"                                         , 0.66   ,
  "litre"      , "canned, dried and wild vegetables"                      , 0.3    ,
  "pieces"     , "buns, cakes and biscuits"                               , 0.1 # guess
)

# Append kg (identity) and gram conversions for every item
unique_items <- unique(food_conv$itemcode)

food_conv <- dplyr::bind_rows(
  food_conv,
  tibble::tibble(
    unit = rep("kilograms", length(unique_items)),
    itemcode = unique_items,
    conv = 1
  ),
  tibble::tibble(
    unit = rep("grams", length(unique_items)),
    itemcode = unique_items,
    conv = KG_PER_GRAM
  )
) %>%
  dplyr::distinct()

# =============================================================================
# UNIT CONVERSION: all quantity columns → kilograms
# =============================================================================

convert_to_kg <- function(df, qty_col, unit_col, items_ref) {
  df %>%
    dplyr::left_join(
      dplyr::distinct(items_ref, itemcode, unit, .keep_all = TRUE),
      by = c("itemcode", setNames("unit", unit_col))
    ) %>%
    dplyr::mutate(
      "{qty_col}_kg" := dplyr::case_when(
        is.na(.data[[qty_col]]) ~ NA_real_, # source not reported — not a conversion failure
        .data[[qty_col]] == 0 & is.na(.data[[unit_col]]) ~ 0, # structural zero — unit not recorded
        .data[[unit_col]] == "kilograms" ~ .data[[qty_col]],
        .data[[unit_col]] == "grams" ~ .data[[qty_col]] * KG_PER_GRAM,
        !is.na(conv) ~ .data[[qty_col]] * conv,
        TRUE ~ NA_real_ # genuine missing conversion — flag upstream
      )
    ) %>%
    dplyr::select(-conv) #, -all_of(unit_col)
}

recall_kg <- recall %>%
  convert_to_kg("quantity", "unit", food_conv) %>%
  convert_to_kg("purchases", "u_bought", food_conv) %>%
  convert_to_kg("production", "u_produced", food_conv) %>%
  convert_to_kg("gifts", "u_gifts", food_conv)

# =============================================================================
# DIAGNOSTIC: distinguish unmapped units from amounts with no unit recorded
# =============================================================================

quantity_specs <- list(
  c(value = "quantity", unit = "unit", converted = "quantity_kg"),
  c(value = "purchases", unit = "u_bought", converted = "purchases_kg"),
  c(value = "production", unit = "u_produced", converted = "production_kg"),
  c(value = "gifts", unit = "u_gifts", converted = "gifts_kg")
)

collect_unit_issues <- function(issue_type) {
  dplyr::bind_rows(lapply(quantity_specs, function(spec) {
    value_col <- unname(spec[["value"]])
    unit_col <- unname(spec[["unit"]])
    converted_col <- unname(spec[["converted"]])

    rows <- recall_kg %>%
      dplyr::filter(
        consumed == "yes",
        !is.na(.data[[value_col]]),
        .data[[value_col]] != 0,
        is.na(.data[[converted_col]])
      )

    if (issue_type == "unmapped_unit") {
      rows <- rows %>% dplyr::filter(!is.na(.data[[unit_col]]))
    } else {
      rows <- rows %>% dplyr::filter(is.na(.data[[unit_col]]))
    }

    rows %>%
      dplyr::transmute(
        y4_hhid,
        itemcode,
        issue_type = issue_type,
        quantity_field = value_col,
        quantity = .data[[value_col]],
        unit_field = unit_col,
        unit = .data[[unit_col]],
        converted_kg = .data[[converted_col]]
      )
  }))
}

# Only a nonzero amount with a recorded unit and no converted value is an
# unresolved conversion. Grams and kilograms are handled directly above.
missing_conversions <- collect_unit_issues("unmapped_unit")

# A nonzero amount with its own unit field missing is a separate survey-data
# issue. Do not misreport it as an absent grams/kilograms conversion factor.
missing_units <- collect_unit_issues("missing_source_unit")

if (nrow(missing_conversions) > 0) {
  # 🚩 FLAG UNIT: Nonzero consumed quantities have an unrecognized recorded unit.
  message(
    "impute/recall.R: ",
    nrow(missing_conversions),
    " nonzero consumed quantity record(s) have no conversion for the recorded unit."
  )
  print(
    missing_conversions %>%
      dplyr::count(itemcode, unit, quantity_field, sort = TRUE)
  )
}

# Report nonzero values whose corresponding purchase/production/gift unit is missing.
if (nrow(missing_units) > 0) {
  message(
    "impute/recall.R: ",
    nrow(missing_units),
    " nonzero consumed-quantity record(s) have a missing source unit."
  )
  print(missing_units %>% dplyr::count(itemcode, quantity_field, sort = TRUE))
}

# Save separate diagnostics for review.
readr::write_csv(
  missing_conversions,
  here::here(
    "data",
    "processed",
    "01",
    "impute",
    "recall_missing_conversions.csv"
  )
)
readr::write_csv(
  missing_units,
  here::here("data", "processed", "01", "impute", "recall_missing_units.csv")
)

# =============================================================================
# OUTPUT
# =============================================================================

saveRDS(
  recall_kg,
  here::here("data", "processed", "01", "impute", "recall.rds"),
  compress = TRUE
)

message("impute/recall.R: recall data cleaned and saved.")
