# Scripts

Analysis scripts, written in Quarto, one folder per experiment:

- `Expt1/`: Experiment 1 (high-quality vs. standard-quality webcam),
  described below.
- `Expt2/`: Experiment 2 (chin rest vs. no chin rest). Copies of the
  Experiment 1 scripts with paths switched to `Data/Expt2/` and
  `Output/Expt2/`; the Gorilla file names, condition codes, and labels
  still need adapting (see the note at the top of each script). They join
  the pipeline when `"Expt2"` is added to `experiments` in `_targets.R`.

The Experiment 1 scripts, in `Expt1/`, are run in order
by the {targets} pipeline (`targets::tar_make()` from the project folder;
see the main README). Each script reads the files saved by the step before
it, writes its own, and is rendered to an HTML report next to it
(e.g. `02-filter.html`).

| Script | What it does | Reads | Writes |
|---|---|---|---|
| `01-load-data.qmd` | Merges the per-trial webcam gaze files (`webgazeR::merge_webcam_files()`); tidies trial-level accuracy/RT and audio onsets; merges the two versions of the demographics questionnaire; builds the participant key (IDs, condition, calibration pass/fail) and attaches it to the gaze and trial data; computes sampling rates. | `Data/Expt1/Questionaires/*.csv`, `Data/Expt1/Raw/Eye-tracking/uploads/` | `Data/Expt1/Processed/edat.rds`, `trial_data.rds`, `quest.rds`, `subj_info.rds` |
| `02-filter.qmd` | Counts calibration pass/fail by condition (all participants); saves the calibration file for the attrition analysis; removes the 4 practice trials (trials 1–4); applies participant exclusions in order: (1) failed calibration, (2) accuracy < 80% across the 60 experimental trials, with no response counted as incorrect, (3) English not learned before age 4. Vision items are tabulated but not used for exclusion. Saves a per-participant exclusion log. | Processed files from 01, raw task file | `Data/Expt1/Processed/calibration_status.csv`, `exclusion_log.*`, `edat_filtered.rds`, `trial_data_filtered.rds` |
| `03-webgazeR.qmd` | Eye-tracking preprocessing with {webgazeR}, following the [webgazeR vignette](https://jgeller112.github.io/webgazeR/vignettes/webgazeR_vignette.html) and the registered report: (1) sampling rate summarised **by webcam condition** (table + histogram), then participants and trials < 30 Hz removed; (2) correct trials only, RTs beyond ±2.5 SD per participant removed; (3) trials/participants with > 30% gaze off screen removed, remaining off-screen samples dropped; (4) convergence/confidence check (not possible with this export); (5) gaze assigned to the four standard screen quadrants, with looks coded to target, cohort, and unrelated (U; U2 not used); (6) time-locked to word onset (audio onset + 100 ms of leading silence); (7) participants with < 40 usable trials removed (`apply_min_trials <- TRUE`; set to `FALSE` for a sensitivity check). Plots the time course of looks by condition. | `edat_filtered.rds`, `trial_data_filtered.rds`, `exclusion_log.rds` | `Data/Expt1/Processed/gaze_aoi.rds`, `trial_data_clean.rds`, `exclusion_log_final.*`; `Output/Expt1/sampling_rate.rds`, `sampling_rate_by_condition.csv/.png`, `trial_exclusions_by_condition.csv` |
| `04-demographics-exclusions.qmd` | Demographics table for the final sample by condition; Sankey plot of participant flow through all exclusions (02 and 03). | Processed files from 01–03 | `Output/Expt1/demographics_table.*`, `exclusion_sankey.png/.pdf` |
| `05-analysis.qmd` | Confirmatory analyses. **Attrition (H1c):** `glm(calibration ~ camera, family = binomial)` on all participants; predicted pass rates and the high-quality minus standard difference in percentage points with {marginaleffects}; one-tailed test with 90% CIs. **Competition (H1a) and onsets (H1b):** cohort-vs-unrelated head-to-head data structured as in `Power/Power_RR.qmd` (winner-take-all per bin, ties dropped, counts per participant × bin; 100 ms bins when 50 ms bins have empty cells, per the RR footnote; window 100–1200 ms from audio-clip onset = 0–1100 ms from word onset); binomial GAMMs with AR(1), unordered and ordered camera factor, as in the RR listings; H1b reported as the **divergence onset** between webcams (`get_onsets(difference_curve = TRUE)`, both models, both directions), with the preregistered per-webcam onset comparison also kept (10,000 simulations each). | `calibration_status.csv`, `gaze_aoi.rds` | `Output/Expt1/attrition_results.rds`, `gamm_onset_results.rds`, `onset_table.csv`, `gamm_onsets.png` |

The exclusion rules follow the Stage 1 registered report's "Data
Preprocessing and Exclusions" section. The convergence/confidence trial
exclusion can't be applied because those columns aren't in this Gorilla
export.

## Conventions

- Paths use `here::here()`, so the scripts run from anywhere in the project.
- Warnings and messages are hidden in the rendered reports (`execute:` in each
  script's header).
- Shared helper functions live in `R/` (see `R/README.md`).
- Condition codes: `HQC` = high-quality webcam, `LQC` = standard-quality
  webcam. In `05-analysis.qmd` these become the factor `camera`
  (`Standard` = reference, `High quality`).
