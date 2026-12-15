# Data

```
Data
├── Expt1
│   ├── Questionaires                         Gorilla exports (one row per logged event)
│   │   ├── data_exp_272183-vall_questionnaires.csv
│   │   └── data_exp_272183-vall_tasks.csv
│   ├── Raw
│   │   └── Eye-tracking
│   │       └── uploads                       one gaze file per participant × trial
│   └── Processed                             written by Scripts/Expt1/01 and 02 (do not edit)
└── Expt2                                     (data collection not started)
```

The raw files are exports from Gorilla experiment 272183 (all versions,
`vall`). The processed files are rebuilt from the raw files by
`targets::tar_make()`; never edit them by hand.

## Participant IDs and conditions

- **Participant Private ID** (`subject` in the processed data): Gorilla's
  numeric ID, e.g. `16519311`. It links all files.
- **Participant Public ID** (`participant_public_id`): counterbalancing
  number + condition code, e.g. `12HQC`.
- **Condition** (`condition`): the code after the number.
  - `HQC`: high-quality external webcam
  - `LQC`: standard-quality external webcam

## Raw data

### `Questionaires/data_exp_272183-vall_questionnaires.csv`

Consent form and demographics questionnaire. One row per participant per
questionnaire task (`Task Name` = `Consent_Form_BC` or `Questionnaire (new)`).

The demographics questionnaire was edited during data collection (task
versions 2, 3, 4), so Gorilla exported **two sets of columns** for the same
questions: the second set repeats the names of the first (read into R with
suffixes `_1`/`_2` by `janitor::clean_names()`). Early participants answered
in the first set, later ones in the second. `01-load-data.qmd` merges them.

| Column (Gorilla) | Description |
|---|---|
| Event Index … Task Version | Standard Gorilla metadata (timestamps, experiment/version, participant IDs, device, OS, browser, screen size, task name/version). |
| `branch-qupe` | **Calibration outcome**: `Pass` or `Fail` (the Gorilla branch after webcam calibration). |
| `branch-3g5u` | Consent branch (`agree`). |
| `counterbalance-n6gz` | Counterbalancing node. |
| `consent object-4 Response` | Consent response. |
| `response-1 object-4 Value` | Age (years). |
| `response-2 object-5 Response` | Sex (first questionnaire version only). |
| `response-3 object-6 Response` | Dialect region (`__other` = "Other"). |
| `response-4 object-7 Response` | Ethnicity (Hispanic or Latino / Not Hispanic or Latino / Decline to state). |
| `response-5 object-8 <race>` | Race, one checkbox column per category (1 = selected). |
| `response-8 object-9 Response` | High glasses/contact prescription (yes/no). |
| `response-9 object-3 Response` | Medication affecting performance (yes/no). |
| `response-10 object-2 <item>` | Worn during the study, one checkbox per item: eye glasses, contacts, make-up, hat, strip/individual eyelashes (1 = selected). |
| `Multiple Choice object-10 Response` | Learned English before age 4 (yes/no). Not asked in the earliest version. |
| `… Quantised` | Gorilla's numeric coding of the response before it. |

### `Questionaires/data_exp_272183-vall_tasks.csv`

Every event logged during the VWP task and the debrief, one row per event
(display change, audio start, response, timeout, …).

| Column | Description |
|---|---|
| Event Index … Task Version, `branch-qupe` | Gorilla metadata and calibration branch, as above. |
| `Trial Number` | Trial number within the task (1–4 practice, 5–64 experimental). Participants who failed calibration saw a shorter version. |
| `Display` | Display name. `ET` is the eye-tracking (VWP) trial display; others are instructions, practice (`prac`), calibration, etc. |
| `Response Type` | `response` (participant clicked an image), `timedOut`, `info`, `continue`, `action`. |
| `Response` | Image clicked, or event text (e.g. `audio started`). |
| `Reaction Time` | ms from display onset to the event. For `Audio` rows with response `audio started`, this is the audio onset time. |
| `Correct` | 1 = clicked the target, 0 = otherwise. |
| `Object Name` | Screen object (`tlpic`, `trpic`, `blpic`, `brpic` = image quadrants; `Audio`; …). |
| `Spreadsheet: tlpic`, `trpic`, `blpic`, `brpic` | Image file shown in the top-left, top-right, bottom-left, bottom-right quadrant. |
| `Spreadsheet: tlcode` … `brcode` | Role of each quadrant's image: `T` target, `C` onset cohort, `U`/`U2` unrelated, `R` related. |
| `Spreadsheet: trialtype` | Trial type from the roles above. Trials 1–4 are **practice** (`TCRU`, `TRUU`, `TUUU`); trials 5–64 are the 60 experimental `TCUU` (target–cohort–unrelated–unrelated) trials. |
| `Spreadsheet: targetword`, `soundfile` | Target image and its audio file. |
| `store_failed_calibration_attempt` | Flag set on failed calibration attempts. |

### `Raw/Eye-tracking/uploads/`

One CSV per recording, named
`272183-<version>-<private ID>-task-<node>-<schedule>-<recording>-<trial>-<screen>.csv`.

- `…labbvwp-collection-…csv`: webcam gaze during a VWP trial (used in the analysis).
- `…calibration-…csv`: calibration recordings (not analyzed). These also
  include calibration point/centroid positions, `Interval`, `Failures`, and
  `Face Detection Confidence`.

Columns of the trial (`labbvwp-collection`) files:

| Column | Description |
|---|---|
| Experiment ID, Experiment Version, Tree Node Key, Schedule ID | Gorilla metadata. |
| Participant Private ID | Links to the other files. |
| Spreadsheet, Spreadsheet Index | Trial list and its row. The row is **not** the trial number (it is offset by 4–6, differently per participant); use Trial Number. |
| Display, Trial Number, Screen, Screen ID, Screen Index, Screen Counter | Where in the task the recording was made. Trial Number matches `Trial Number` in the task export; the VWP display is screen 4. |
| Filename | Recording name. |
| Timestamp | Unix time (ms). |
| Elapsed | ms since the recording started. |
| Type | `prediction` (a gaze sample) or `zone` (an area-of-interest definition). |
| Predicted Gaze X, Predicted Gaze Y | Estimated gaze position (pixels). |
| Predicted Gaze X Normalised, Predicted Gaze Y Normalised | Gaze position as a proportion of the screen (0–1). |
| Zone Name, Zone UID | Area of interest (`tlpic`, `trpic`, `blpic`, `brpic`). |
| Zone X, Zone Y, Zone W, Zone H | AOI position and size (pixels). |
| Zone X/Y/W/H Normalised | AOI position and size as proportions of the screen. |

## Processed data (`Expt1/Processed/`)

Written by `Scripts/Expt1/01-load-data.qmd` (01) and `Scripts/Expt1/02-filter.qmd` (02).

| File | Made by | One row per | Description |
|---|---|---|---|
| `subj_info.rds` | 01 | participant (N = 118) | Participant key: IDs, condition, calibration. |
| `quest.rds` | 01 | participant | Demographics (both questionnaire versions merged). |
| `edat.rds` | 01 | gaze sample | Merged webcam gaze for all participants with gaze files. |
| `trial_data.rds` | 01 | trial with a response | Trial-level accuracy, RT, display, audio onset, sampling rate. |
| `calibration_status.csv` | 02 | participant | Condition and calibration (1/0), for the attrition analysis. |
| `exclusion_log.csv` / `.rds` | 02 | participant | Which exclusion step (if any) removed each participant. |
| `edat_filtered.rds` | 02 | gaze sample | `edat` after removing practice trials and excluded participants. |
| `trial_data_filtered.rds` | 02 | trial | `trial_data` after removing practice trials and excluded participants. |
| `gaze_aoi.rds` | 03 | gaze sample | Final cleaned gaze: AOI-coded, time-locked to word onset. **Use this for the eye-tracking analyses.** |
| `trial_data_clean.rds` | 03 | trial | Final trials (correct, RT-trimmed, ≥ 30 Hz, ≤ 30% off screen), with image roles and quadrants. |
| `exclusion_log_final.csv` / `.rds` | 03 | participant | `exclusion_log` plus the eye-tracking exclusions. Defines the final sample. |

### `subj_info.rds`

| Column | Description |
|---|---|
| `subject` | Participant Private ID. |
| `participant_public_id` | e.g. `12HQC`. |
| `condition` | `HQC` or `LQC`. |
| `calibration` | `Pass` or `Fail`. |

### `calibration_status.csv`

| Column | Description |
|---|---|
| `participant` | Public ID. |
| `subject_private_id` | Private ID. |
| `condition` | `HQC` or `LQC`. |
| `calibration` | 1 = passed calibration, 0 = failed. |

### `exclusion_log.csv`

| Column | Description |
|---|---|
| `subject`, `participant_public_id`, `condition`, `calibration` | As in `subj_info`. |
| `excluded_at` | First exclusion step the participant failed: `Calibration`, `Accuracy` (< 80% over the 60 experimental trials, no response = incorrect), `English` (did not learn English before age 4). Empty = included. |
| `included` | `TRUE` if in the final sample. |

### `quest.rds`

| Column | Description |
|---|---|
| `subject`, `condition` | As above. |
| `age` | Years. |
| `sex` | Only asked in the first questionnaire version. |
| `dialect` | Dialect region. |
| `ethnicity` | Hispanic or Latino / Not Hispanic or Latino / Decline to state. |
| `medication_impairment` | yes/no. |
| `high_prescription` | yes/no. |
| `english_before_4` | yes/no; `NA` if not asked (1HQC, 1LQC). |
| `eye_glasses`, `contacts`, `make_up`, `hat`, `eyelashes` | Worn during the study: `1` = yes, `0` = no, `NA` = not answered. |
| `race_*` | One column per race category: `1` = selected, `0` = not. |

### `edat.rds` / `edat_filtered.rds`

| Column | Description |
|---|---|
| `subject` | Private ID. |
| `trial` | Trial Number (1–4 practice, removed in the `_filtered` file; 5–64 experimental). |
| `time` | ms since the recording started. |
| `x`, `y` | Normalised gaze position (0–1). |
| `screen_index` | Screen (4 = VWP display). |
| `type` | `prediction`. |
| `participant_public_id`, `condition`, `calibration` | From `subj_info`. |

### `trial_data.rds` / `trial_data_filtered.rds`

Only trials on which the participant responded (timeouts are not included).

| Column | Description |
|---|---|
| `subject`, `trial` | Private ID and Trial Number (matches `trial` in `edat`). |
| `acc` | 1 = clicked the target. |
| `RT` | Response time (ms). |
| `TL`, `TR`, `BL`, `BR` | Image in each quadrant. |
| `spreadsheet_tlcode` … `spreadsheet_brcode` | Role of each quadrant's image (T, C, U, U2, R). |
| `spreadsheet_trialtype` | Trial type (e.g. `TCUU`). |
| `spreadsheet_targetword` | Target image. |
| `targ_loc` | Quadrant clicked (`tlpic`, …). |
| `response` | Image clicked. |
| `condition`, `participant_public_id`, `calibration` | Participant info. |
| `RT_audio` | Audio onset (ms from display onset). |
| `n_times`, `max_time` | Number of gaze samples and recording length in the trial. |
| `SR_trial`, `SR_subject` | Sampling rate (Hz) for the trial and the participant's mean. |

### `exclusion_log_final.csv`

Same columns as `exclusion_log.csv`. `excluded_at` can also be
`Sampling rate` (participant mean < 30 Hz), `Out of bounds` (> 30% of gaze
samples off screen), or `Too few trials` (< 40 usable trials after all
trial-level exclusions; can be switched off for a sensitivity check in
`03-webgazeR.qmd`).

### `gaze_aoi.rds`

One row per on-screen gaze sample in a usable trial.

| Column | Description |
|---|---|
| `subject`, `trial`, `participant_public_id`, `condition` | As above. |
| `time` | ms from **word onset** (gaze time − audio onset − 100 ms of leading silence). Negative = before the word. |
| `x`, `y` | Normalised gaze position (0–1, origin bottom-left). |
| `trial_missing_percentage`, `subject_missing_percentage` | % of samples off screen in the trial / for the participant (from `gaze_oob()`). |
| `RT`, `RT_audio` | Response time and audio onset (ms from display onset). |
| `targ_quad`, `cohort_quad`, `unrelated_quad`, `unrelated2_quad` | Quadrant (`TL`, `TR`, `BL`, `BR`) holding each image. |
| `AOI`, `quad` | Quadrant the sample falls in (`AOI` index 1–4 = TL, TR, BL, BR; `NA` = on a quadrant boundary). |
| `target`, `cohort`, `unrelated` | 1 = sample is on that image, 0 = not. The unrelated competitor is **U**; U2 is not used in the analysis (its quadrant is kept for reference). |

AOIs are the four standard screen quadrants (each 0.5 × 0.5 of the screen),
as in the webgazeR vignette.

### `trial_data_clean.rds`

`trial_data_filtered` columns for the final trials, plus:

| Column | Description |
|---|---|
| `Target`, `Cohort`, `Unrelated`, `Unrelated2` | Image file in each role. |
| `targ_quad`, `cohort_quad`, `unrelated_quad`, `unrelated2_quad` | Quadrant holding each role's image. |
| `n_times`, `max_time`, `SR_trial`, `SR_subject` | Recomputed on the filtered gaze data. |
