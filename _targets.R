# {targets} pipeline for Experiment 1
#
# Run everything (only out-of-date steps re-run):
#   targets::tar_make()
# See the dependency graph:
#   targets::tar_visnetwork()
# Check what is out of date without running:
#   targets::tar_outdated()
#
# Steps, in order:
#   01-load-data.qmd     raw Gorilla exports -> Data/Expt1/Processed/*.rds
#   02-filter.qmd        exclusions (calibration, accuracy, English)
#   03-webgazeR.qmd      eye-tracking preprocessing: sampling rate, trial
#                        filters, out-of-bounds, AOIs, time-locking
#   04-demographics...   demographics table + exclusion Sankey (Output/Expt1)
#   05-analysis.qmd      confirmatory analyses (attrition glm, ...)
#   manuscript           renders the manuscript after all outputs are current

library(targets)

tar_source("R/pipeline.R")

processed <- "Data/Expt1/Processed"
output <- "Output/Expt1"

list(
  # ---- Raw data (tracked by content: edits trigger a re-run) -------------
  tar_target(raw_tasks,
    "Data/Expt1/Questionaires/data_exp_272183-vall_tasks.csv",
    format = "file"
  ),
  tar_target(raw_questionnaires,
    "Data/Expt1/Questionaires/data_exp_272183-vall_questionnaires.csv",
    format = "file"
  ),
  tar_target(raw_gaze,
    "Data/Expt1/Raw/Eye-tracking/uploads", # whole folder of per-trial gaze files
    format = "file"
  ),

  # ---- Shared code --------------------------------------------------------
  tar_target(table_functions, "R/tables.R", format = "file"),
  tar_target(report_functions, "R/report.R", format = "file"),

  # ---- 01: load ------------------------------------------------------------
  tar_target(script_load, "Scripts/01-load-data.qmd", format = "file"),
  tar_target(
    loaded,
    render_step(
      script_load,
      outputs = file.path(processed, c(
        "edat.rds", "trial_data.rds", "quest.rds", "subj_info.rds"
      )),
      raw_tasks, raw_questionnaires, raw_gaze
    ),
    format = "file"
  ),

  # ---- 02: filter / exclusions ----------------------------------------------
  tar_target(script_filter, "Scripts/02-filter.qmd", format = "file"),
  tar_target(
    filtered,
    render_step(
      script_filter,
      outputs = file.path(processed, c(
        "calibration_status.csv", "exclusion_log.csv", "exclusion_log.rds",
        "edat_filtered.rds", "trial_data_filtered.rds"
      )),
      loaded, raw_tasks # 02 reads the raw task file to compute accuracy
    ),
    format = "file"
  ),

  # ---- 03: eye-tracking preprocessing (webgazeR) ---------------------------
  tar_target(script_webgazer, "Scripts/03-webgazeR.qmd", format = "file"),
  tar_target(
    eyetracking,
    render_step(
      script_webgazer,
      outputs = c(
        file.path(processed, c(
          "gaze_aoi.rds", "trial_data_clean.rds",
          "exclusion_log_final.rds", "exclusion_log_final.csv"
        )),
        file.path(output, c(
          "sampling_rate.rds", "sampling_rate_by_condition.csv",
          "sampling_rate_by_condition.png", "trial_exclusions_by_condition.csv",
          "vwp_curves.png", "vwp_curves.pdf"
        ))
      ),
      filtered
    ),
    format = "file"
  ),

  # ---- 04: demographics table + exclusion Sankey ----------------------------
  tar_target(script_demographics, "Scripts/04-demographics-exclusions.qmd", format = "file"),
  tar_target(
    demographics,
    render_step(
      script_demographics,
      outputs = file.path(output, c(
        "demographics_table.rds", "demographics_table.csv",
        "demographics_table.html",
        "exclusion_sankey.png", "exclusion_sankey.pdf"
      )),
      eyetracking, table_functions # final sample depends on 03's exclusions
    ),
    format = "file"
  ),

  # ---- 05: analyses ---------------------------------------------------------
  tar_target(script_analysis, "Scripts/05-analysis.qmd", format = "file"),
  tar_target(
    analysis,
    render_step(
      script_analysis,
      outputs = file.path(output, c(
        "attrition_results.rds", "gamm_onset_results.rds",
        "onset_table.csv", "divergence_onset_table.csv",
        "gamm_onsets.png", "gamm_diffcurve_onset.png",
        "gamm_figure.png", "gamm_figure.pdf",
        "diff_curve_simultaneous.png", "diff_curve_simultaneous.pdf"
      )),
      filtered, eyetracking, report_functions
    ),
    format = "file"
  ),

  # ---- Manuscript -----------------------------------------------------------
  tar_target(manuscript_qmd, "manuscript/web2lab-RR_stage2.qmd", format = "file"),
  tar_target(
    manuscript,
    render_manuscript(manuscript_qmd, eyetracking, demographics, analysis, table_functions, report_functions,
                      # the manuscript's HTML shows the scripts' code, so re-render when they change
                      script_load, script_filter, script_webgazer, script_demographics, script_analysis),
    format = "file"
  )
)
