# =============================================================================
# 00_run_pipeline.R
# PURPOSE: Run the full Project 01 pipeline in sequence
# Run this script to reproduce all outputs from raw data
# =============================================================================

library(here)

# =============================================================================
# UTILITIES: Flow construction and Sankey visualisation
# Load before analysis scripts — mfafun(), sankey(), and household-level wrappers
# depend on helper functions (sm, calc, cl) defined in functions.R, which is sourced
# in the first analysis script that needs it (06_mfa_input.R sources functions.R).
# Sourcing here ensures wrappers are available pipeline-wide.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "functions.R"))
source(here::here("01-smallholder-material-flow", "scripts", "utils", "mfa_flow.R"))  # flow construction + Sankey utilities

# =============================================================================
# STAGE 1: Load raw data
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "01_load_raw.R"))

# =============================================================================
# STAGE 2: Clean survey sections
# These scripts standardize the survey sections and write base inputs to
# data/processed/01/clean/. Estimation and assumption-based transforms follow in 2b.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "clean", "household_roster.R"))  # SPINE — run first
source(here::here("01-smallholder-material-flow", "scripts", "clean", "crops.R"))
source(here::here("01-smallholder-material-flow", "scripts", "clean", "recall.R"))
source(here::here("01-smallholder-material-flow", "scripts", "clean", "ag_produce.R"))
source(here::here("01-smallholder-material-flow", "scripts", "clean", "animals.R"))
source(here::here("01-smallholder-material-flow", "scripts", "clean", "animal_products.R"))
source(here::here("01-smallholder-material-flow", "scripts", "clean", "milk.R"))
source(here::here("01-smallholder-material-flow", "scripts", "clean", "destinations.R"))


# =============================================================================
# STAGE 2b: Tiered imputation and assumption-based estimation
# Tier 1: complete/reconcile using survey evidence. Tier 2: apply reference
# factors and explicit domain assumptions. Tier 3: external/model estimates.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "impute", "crops.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "recall.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "animals.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "ag_produce.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "animal_products.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "milk.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "destinations.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "yield_gap.R"))
source(here::here("01-smallholder-material-flow", "scripts", "impute", "processed_crops.R"))

# =============================================================================
# STAGE 3: Build household-level dataset
# Joins all section outputs into one row per household.
# Resolves cross-section dependencies (C02–C06).
# Applies structural zero guards.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "04_build_households.R"))

# =============================================================================
# STAGE 4: Exclusions audit
# Profile all exclusions from clean/ and 04_build_households.R with counts and reasons.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "05_exclusions_audit.R"))

# =============================================================================
# STAGE 5: MFA input preparation
# Prepare household-level input matrix (flow allocation, residue, mass balance).
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "06_mfa_input.R"))

# =============================================================================
# STAGE 6: MFA analysis
# Run Multiple Factor Analysis; extract factor scores, loadings, variance.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "07_mfa_analysis.R"))

# =============================================================================
# STAGE 7: Uncertainty quantification
# Monte Carlo simulation over key parameter assumptions.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "08_uncertainty.R"))

# =============================================================================
# STAGE 8: Outputs
# Generate all tables, charts, and export files.
# =============================================================================

source(here::here("01-smallholder-material-flow", "scripts", "09_outputs.R"))

# =============================================================================
# NOTE: Survey weighting — two candidate scripts archived (06.1_Survey_weighting.R
# and 0x_Weighting.R). One canonical weighting script must be selected and integrated
# before publishing final results. See scripts/archive/README_archive.md for details.
# See docs/ASSUMPTIONS_AND_MISSING_DATA.md Q09.
# =============================================================================

message("00_run_pipeline.R: All stages complete.")
