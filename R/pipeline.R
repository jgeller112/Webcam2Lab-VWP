# Helpers for the {targets} pipeline (_targets.R).
#
# Each analysis step is a Quarto script in Scripts/ that reads the previous
# step's saved files and writes its own. `render_step()` renders one script
# to HTML and returns the files it produced, so {targets} can track them
# (format = "file") and re-run downstream steps only when they change.

render_step <- function(qmd, outputs, ...) {
  # `...` holds the upstream targets this step depends on. They are not
  # used here; passing them makes {targets} build them first and re-run
  # this step whenever they change.
  quarto::quarto_render(qmd, output_format = "html", quiet = TRUE)

  html <- sub("\\.qmd$", ".html", qmd)
  missing <- outputs[!file.exists(outputs)]
  if (length(missing)) {
    stop("Rendering ", qmd, " did not produce: ", paste(missing, collapse = ", "))
  }
  c(outputs, html)
}

# Render the manuscript in every format set in _quarto.yml (Typst PDF,
# HTML, Word) and return whichever output files exist.
render_manuscript <- function(qmd, ...) {
  # Quarto copies Typst packages from the read-only Nix store into .quarto/
  # and keeps their read-only permissions, so the next render can't
  # overwrite them; make the cache writable first
  if (dir.exists(".quarto")) system2("chmod", c("-R", "u+w", ".quarto"))
  quarto::quarto_render(qmd, quiet = TRUE)
  stem <- tools::file_path_sans_ext(qmd)
  outs <- paste0(stem, c(".pdf", ".docx", ".html"))
  outs[file.exists(outs)]
}

# All targets for one experiment (01-05), named with the experiment as a
# prefix (e.g. expt1_loaded, expt2_analysis). Scripts live in
# Scripts/<Expt>/, data in Data/<Expt>/, outputs in Output/<Expt>/.
# The raw inputs are tracked as whole folders, so adding or editing any
# Gorilla export re-runs the experiment from the load step.
experiment_targets <- function(expt, steps = c("loaded", "filtered", "eyetracking", "demographics", "analysis")) {
  p <- tolower(expt) # target-name prefix, e.g. "expt1"
  nm <- function(x) paste0(p, "_", x)
  sym <- function(x) as.symbol(nm(x))
  scripts <- file.path("Scripts", expt)
  processed <- file.path("Data", expt, "Processed")
  output <- file.path("Output", expt)
  file_target <- function(name, path) {
    targets::tar_target_raw(nm(name), path, format = "file")
  }
  step <- function(name, script, outputs, deps) {
    targets::tar_target_raw(
      nm(name),
      as.call(c(
        list(quote(render_step), sym(paste0("script_", script)), outputs = outputs),
        lapply(deps, as.symbol)
      )),
      format = "file"
    )
  }

  all_steps <- list(
    # raw data
    file_target("raw_questionnaires", file.path("Data", expt, "Questionaires")),
    file_target("raw_gaze", file.path("Data", expt, "Raw", "Eye-tracking", "uploads")),

    # scripts
    file_target("script_load", file.path(scripts, "01-load-data.qmd")),
    file_target("script_filter", file.path(scripts, "02-filter.qmd")),
    file_target("script_webgazer", file.path(scripts, "03-webgazeR.qmd")),
    file_target("script_demographics", file.path(scripts, "04-demographics-exclusions.qmd")),
    file_target("script_analysis", file.path(scripts, "05-analysis.qmd")),

    # 01: load
    step("loaded", "load",
      outputs = file.path(processed, c("edat.rds", "trial_data.rds", "quest.rds", "subj_info.rds")),
      deps = nm(c("raw_questionnaires", "raw_gaze"))
    ),
    # 02: filter / exclusions (also reads the raw task file)
    step("filtered", "filter",
      outputs = file.path(processed, c(
        "calibration_status.csv", "exclusion_log.csv", "exclusion_log.rds",
        "edat_filtered.rds", "trial_data_filtered.rds"
      )),
      deps = nm(c("loaded", "raw_questionnaires"))
    ),
    # 03: eye-tracking preprocessing (webgazeR)
    step("eyetracking", "webgazer",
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
      deps = nm("filtered")
    ),
    # 04: demographics table + exclusion Sankey
    step("demographics", "demographics",
      outputs = file.path(output, c(
        "demographics_table.rds", "demographics_table.csv",
        "demographics_table.html",
        "exclusion_sankey.png", "exclusion_sankey.pdf"
      )),
      deps = c(nm("eyetracking"), "table_functions")
    ),
    # 05: analyses
    step("analysis", "analysis",
      outputs = file.path(output, c(
        "attrition_results.rds", "gamm_onset_results.rds",
        "onset_table.csv", "divergence_onset_table.csv",
        "gamm_onsets.png", "gamm_diffcurve_onset.png",
        "gamm_figure.png", "gamm_figure.pdf",
        "diff_curve_simultaneous.png", "diff_curve_simultaneous.pdf"
      )),
      deps = c(nm(c("filtered", "eyetracking")), "report_functions")
    )
  )
  # keep the input targets plus the requested steps
  step_names <- nm(c("loaded", "filtered", "eyetracking", "demographics", "analysis"))
  keep <- vapply(all_steps, function(t) {
    n <- t$settings$name
    !n %in% step_names || n %in% nm(steps)
  }, logical(1))
  all_steps[keep]
}
