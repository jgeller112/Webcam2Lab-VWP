# {targets} pipeline for Experiments 1 and 2
#
# Run everything (only out-of-date steps re-run):
#   targets::tar_make()
# Run one experiment only:
#   targets::tar_make(starts_with("expt1_"))
#   targets::tar_make(starts_with("expt2_"))
# See the dependency graph:
#   targets::tar_visnetwork()
# Check what is out of date without running:
#   targets::tar_outdated()
#
# Each experiment has its own scripts (Scripts/Expt1/, Scripts/Expt2/),
# data (Data/ExptN/) and outputs (Output/ExptN/), and its own targets,
# prefixed expt1_ and expt2_. Steps, in order, for each experiment:
#   01-load-data.qmd     raw Gorilla exports -> Data/ExptN/Processed/*.rds
#   02-filter.qmd        exclusions (calibration, accuracy, English)
#   03-webgazeR.qmd      eye-tracking preprocessing: sampling rate, trial
#                        filters, out-of-bounds, AOIs, time-locking
#   04-demographics...   demographics table + exclusion Sankey (Output/ExptN)
#   05-analysis.qmd      confirmatory analyses (attrition glm, GAMMs, onsets)
# Experiment 2 currently runs steps 01-04 (see `expt2_steps` below). The
# manuscript renders after Experiment 1's outputs are current.

library(targets)

tar_source("R/pipeline.R")

# Experiment 2 runs steps 01-04 for now; add "analysis" (05: GAMMs, onsets,
# attrition) once each condition has enough participants to fit them
expt2_steps <- c("loaded", "filtered", "eyetracking", "demographics")

# targets the manuscript waits for (Experiment 1 only, until Experiment 2's
# results are added to the manuscript)
manuscript_deps <- c("expt1_eyetracking", "expt1_demographics", "expt1_analysis")

list(
  # ---- Shared code --------------------------------------------------------
  tar_target(table_functions, "R/tables.R", format = "file"),
  tar_target(report_functions, "R/report.R", format = "file"),

  # ---- Experiments ----------------------------------------------------------
  experiment_targets("Expt1"),
  experiment_targets("Expt2", steps = expt2_steps),

  # ---- Manuscript -----------------------------------------------------------
  tar_target(manuscript_qmd, "manuscript/web2lab-RR_stage2.qmd", format = "file"),
  tar_target_raw(
    "manuscript",
    as.call(c(
      list(quote(render_manuscript), quote(manuscript_qmd)),
      lapply(c(manuscript_deps, "table_functions", "report_functions"), as.symbol)
    )),
    format = "file"
  )
)
