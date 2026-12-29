# Check Wave 5 schemas against the Wave 4 raw sources loaded by Project 01.
# Run from the portfolio root:
#   source("05-wave5-variable-audit/scripts/check_wave5_variables.R")

if (!requireNamespace("haven", quietly = TRUE)) {
  stop("Package 'haven' is required. Install it in an R library you can write to.")
}

# Run this script from the portfolio root so paths stay explicit and the only
# required package is haven.
root <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
wave4_dir <- file.path(root, "data", "raw", "lsms_wave4")
wave5_dir <- file.path(root, "data", "raw", "lsms_wave5")
out_dir <- file.path(root, "05-wave5-variable-audit", "outputs")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Active Wave 4 source files in 01-smallholder-material-flow/scripts/01_load_raw.R.
# This is intentionally a superset of variables referenced downstream.
wave4_sources <- c(
  "hh_sec_a.dta",
  "ag_filters.dta",
  "lf_filters.dta",
  "consumptionNPS4.dta",
  "ag_sec_2a.dta",
  "ag_sec_2b.dta",
  "ag_sec_3a.dta",
  "ag_sec_3b.dta",
  "ag_sec_4a.dta",
  "ag_sec_4b.dta",
  "ag_sec_6a.dta",
  "ag_sec_6b.dta",
  "hh_sec_j1.dta",
  "ag_sec_10.dta",
  "lf_sec_02.dta",
  "lf_sec_04.dta",
  "lf_sec_12.dta",
  "lf_sec_08.dta",
  "lf_sec_06.dta",
  "ag_sec_5a.dta",
  "ag_sec_5b.dta",
  "ag_sec_7a.dta",
  "ag_sec_7b.dta"
)

if (!dir.exists(wave4_dir)) stop("Wave 4 data directory not found: ", wave4_dir)
if (!dir.exists(wave5_dir)) stop("Wave 5 data directory not found: ", wave5_dir)

wave5_paths <- list.files(
  wave5_dir,
  pattern = "\\.dta$",
  full.names = TRUE,
  ignore.case = TRUE
)
if (length(wave5_paths) == 0) stop("No .dta files found in: ", wave5_dir)

read_schema <- function(path) {
  dat <- tryCatch(
    haven::read_dta(path, n_max = 0),
    error = function(e) stop("Could not read Stata metadata for ", path, ": ", conditionMessage(e))
  )
  list(
    variables = names(dat)
  )
}

wave5_schemas <- lapply(wave5_paths, read_schema)
names(wave5_schemas) <- basename(wave5_paths)
wave5_vars <- lapply(wave5_schemas, `[[`, "variables")

missing_wave4_sources <- wave4_sources[!file.exists(file.path(wave4_dir, wave4_sources))]
if (length(missing_wave4_sources) > 0) {
  warning("Wave 4 source files missing locally: ", paste(missing_wave4_sources, collapse = ", "))
}

wave4_sources <- wave4_sources[file.exists(file.path(wave4_dir, wave4_sources))]
wave4_schemas <- lapply(file.path(wave4_dir, wave4_sources), read_schema)
names(wave4_schemas) <- wave4_sources

candidate_rows <- list()
coverage_rows <- list()
summary_rows <- list()

for (source_file in names(wave4_schemas)) {
  source_vars <- wave4_schemas[[source_file]]$variables
  source_stem <- tolower(tools::file_path_sans_ext(source_file))

  shared_by_file <- vapply(wave5_vars, function(vars) sum(source_vars %in% vars), integer(1))
  exact_file <- names(wave5_vars)[tolower(names(wave5_vars)) == paste0(source_stem, ".dta")]

  # Prefer the same filename when present. Otherwise, rank candidates by exact
  # shared variable names; this is a guide for review, not a semantic mapping.
  ranked <- order(shared_by_file, decreasing = TRUE)
  if (length(exact_file) > 0) {
    ranked <- c(match(exact_file[1], names(wave5_vars)), ranked[ranked != match(exact_file[1], names(wave5_vars))])
  }
  top_n <- head(ranked, 5)
  best_file <- names(wave5_vars)[top_n[1]]
  best_shared <- shared_by_file[top_n[1]]
  best_coverage <- if (length(source_vars) == 0) NA_real_ else best_shared / length(source_vars)

  for (j in top_n) {
    candidate_file <- names(wave5_vars)[j]
    candidate_rows[[length(candidate_rows) + 1L]] <- data.frame(
      wave4_source = source_file,
      wave5_candidate = candidate_file,
      shared_variable_names = shared_by_file[j],
      wave4_variable_count = length(source_vars),
      wave5_variable_count = length(wave5_vars[[j]]),
      wave4_schema_coverage = if (length(source_vars) == 0) NA_real_ else shared_by_file[j] / length(source_vars),
      same_filename = tolower(source_file) == tolower(candidate_file),
      stringsAsFactors = FALSE
    )
  }

  missing_all <- character()
  for (variable in source_vars) {
    found_in <- names(wave5_vars)[vapply(wave5_vars, function(vars) variable %in% vars, logical(1))]
    coverage_rows[[length(coverage_rows) + 1L]] <- data.frame(
      wave4_source = source_file,
      wave4_variable = variable,
      present_in_wave5_anywhere = length(found_in) > 0,
      wave5_files_with_same_name = paste(found_in, collapse = "; "),
      present_in_best_candidate = variable %in% wave5_vars[[best_file]],
      best_wave5_candidate = best_file,
      stringsAsFactors = FALSE
    )
    if (length(found_in) == 0) missing_all <- c(missing_all, variable)
  }

  same_name_file <- if (length(exact_file) > 0) exact_file[1] else NA_character_
  same_name_count <- if (!is.na(same_name_file)) sum(source_vars %in% wave5_vars[[same_name_file]]) else NA_integer_
  summary_rows[[length(summary_rows) + 1L]] <- data.frame(
    wave4_source = source_file,
    wave4_variable_count = length(source_vars),
    present_by_exact_name_anywhere = length(source_vars) - length(missing_all),
    missing_by_exact_name_everywhere = length(missing_all),
    exact_filename_wave5_file = same_name_file,
    exact_filename_shared_variables = same_name_count,
    best_candidate_wave5_file = best_file,
    best_candidate_shared_variables = best_shared,
    best_candidate_coverage = best_coverage,
    stringsAsFactors = FALSE
  )
}

schema_inventory <- do.call(rbind, lapply(names(wave5_schemas), function(file) {
  data.frame(
    wave5_file = file,
    variable_count = length(wave5_schemas[[file]]$variables),
    stringsAsFactors = FALSE
  )
}))

utils::write.csv(do.call(rbind, coverage_rows), file.path(out_dir, "wave5_variable_coverage.csv"), row.names = FALSE, na = "")
utils::write.csv(do.call(rbind, summary_rows), file.path(out_dir, "wave5_source_summary.csv"), row.names = FALSE, na = "")
utils::write.csv(do.call(rbind, candidate_rows), file.path(out_dir, "wave5_file_candidates.csv"), row.names = FALSE, na = "")
utils::write.csv(schema_inventory, file.path(out_dir, "wave5_schema_inventory.csv"), row.names = FALSE, na = "")

total_variables <- nrow(do.call(rbind, coverage_rows))
present_variables <- sum(vapply(coverage_rows, function(row) row$present_in_wave5_anywhere, logical(1)))
cat("Wave 4 source files inspected:", length(wave4_schemas), "\n")
cat("Wave 5 Stata files inspected:", length(wave5_schemas), "\n")
cat("Wave 4 source variables:", total_variables, "\n")
cat("Exact variable names found somewhere in Wave 5:", present_variables, "\n")
cat("Exact variable names not found in Wave 5:", total_variables - present_variables, "\n")
cat("Results saved under:", out_dir, "\n")
