# Export variable labels and coded value labels from both local survey waves.
# Run from the portfolio root:
#   source("05-wave5-variable-audit/scripts/export_wave_labels.R")

if (!requireNamespace("haven", quietly = TRUE)) {
  stop("Package 'haven' is required.")
}

root <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
wave_dirs <- c(
  Wave4 = file.path(root, "data", "raw", "lsms_wave4"),
  Wave5 = file.path(root, "data", "raw", "lsms_wave5")
)
out_dir <- file.path(root, "05-wave5-variable-audit", "outputs")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

missing_dirs <- wave_dirs[!dir.exists(wave_dirs)]
if (length(missing_dirs)) stop("Wave directory not found: ", paste(missing_dirs, collapse = ", "))

files <- unlist(lapply(names(wave_dirs), function(wave) {
  paths <- list.files(wave_dirs[[wave]], pattern = "\\.dta$", recursive = TRUE,
                      full.names = TRUE, ignore.case = TRUE)
  setNames(paths, paste(wave, basename(paths), sep = "::"))
}), use.names = TRUE)
if (!length(files)) stop("No Stata files found in either wave directory.")

variable_rows <- list()
value_rows <- list()

for (file_key in names(files)) {
  wave <- sub("::.*$", "", file_key)
  path <- unname(files[[file_key]])
  rel_path <- substring(path, nchar(wave_dirs[[wave]]) + 2L)
  dat <- tryCatch(haven::read_dta(path, n_max = 0), error = function(e) {
    stop("Could not read labels from ", path, ": ", conditionMessage(e))
  })

  for (variable in names(dat)) {
    column <- dat[[variable]]
    variable_label <- attr(column, "label", exact = TRUE)
    if (is.null(variable_label) || is.na(variable_label)) variable_label <- ""
    labels <- attr(column, "labels", exact = TRUE)

    variable_rows[[length(variable_rows) + 1L]] <- data.frame(
      wave = wave,
      file = rel_path,
      variable_name = variable,
      variable_label = as.character(variable_label),
      has_variable_label = nzchar(as.character(variable_label)),
      stringsAsFactors = FALSE
    )

    if (length(labels)) {
      value_rows[[length(value_rows) + 1L]] <- data.frame(
        wave = wave,
        file = rel_path,
        variable_name = variable,
        variable_label = as.character(variable_label),
        value = as.character(unname(labels)),
        value_label = names(labels),
        stringsAsFactors = FALSE
      )
    }
  }
}

variables <- do.call(rbind, variable_rows)
values <- if (length(value_rows)) do.call(rbind, value_rows) else data.frame(
  wave = character(), file = character(), variable_name = character(),
  variable_label = character(), value = character(), value_label = character()
)

# Add an exact-name cross-wave lookup. This is a candidate finder only; a
# shared variable name does not guarantee an unchanged definition or unit.
other_wave <- ifelse(variables$wave == "Wave4", "Wave5", "Wave4")
key <- paste(variables$wave, variables$variable_name, sep = "::")
opposite_key <- paste(other_wave, variables$variable_name, sep = "::")
wave_index <- split(seq_len(nrow(variables)), key)
variables$matching_name_other_wave <- opposite_key %in% names(wave_index)
variables$other_wave_files <- vapply(opposite_key, function(k) {
  idx <- wave_index[[k]]
  if (is.null(idx)) "" else paste(unique(variables$file[idx]), collapse = "; ")
}, character(1))
variables$other_wave_labels <- vapply(opposite_key, function(k) {
  idx <- wave_index[[k]]
  if (is.null(idx)) "" else paste(unique(variables$variable_label[idx][nzchar(variables$variable_label[idx])]), collapse = " | ")
}, character(1))

variables <- variables[order(variables$wave, variables$file, variables$variable_name), ]
values <- values[order(values$wave, values$file, values$variable_name, values$value), ]
utils::write.csv(variables, file.path(out_dir, "wave4_wave5_variable_labels.csv"),
                 row.names = FALSE, na = "")
utils::write.csv(values, file.path(out_dir, "wave4_wave5_value_labels.csv"),
                 row.names = FALSE, na = "")

cat("Stata files inspected:", length(files), "\n")
cat("Variable records exported:", nrow(variables), "\n")
cat("Variables with labels:", sum(variables$has_variable_label), "\n")
cat("Coded value-label entries exported:", nrow(values), "\n")
cat("Results saved under:", out_dir, "\n")
