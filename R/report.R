# Formatted numbers for inline use in the manuscript. The prose is written
# in the manuscript; these helpers only supply the values, e.g.
#
#   ```{r}
#   #| include: false
#   #| eval: true
#   source(here::here("R", "report.R"))
#   att <- attrition_results(readRDS(here::here("Output", "Expt1", "attrition_results.rds")))
#   ```
#
#   ... by `r att$diff` percentage points, `r att$diff_ci`, `r att$z`, `r att$p` ...
#
# Values are Markdown (e.g. *p* in italics), which Quarto renders in every
# format (PDF, Word, HTML).

# APA p-value with its "*p* = " / "*p* < " prefix: no leading zero,
# 3 decimals, "< .001" for very small values.
fmt_p <- function(p) {
  if (p < .001) {
    "*p* < .001"
  } else {
    paste("*p* =", sub("^0", "", sprintf("%.3f", p)))
  }
}

# Number with fixed decimals; APA: comma separator for 1,000 or more and a
# true minus sign
fmt_num <- function(x, digits = 1) {
  sub("^-", "\u2212", formatC(x, format = "f", digits = digits, big.mark = ","))
}

# "90% CI [lo, hi]"
fmt_ci <- function(lo, hi, level, digits = 1) {
  sprintf("%d%% CI [%s, %s]", round(100 * level), fmt_num(lo, digits), fmt_num(hi, digits))
}

# Results of the attrition (calibration failure) analysis in
# Scripts/Expt1/05-analysis.qmd. `res` is Output/Expt1/attrition_results.rds.
attrition_results <- function(res) {
  d <- as.data.frame(res$difference)
  pr <- as.data.frame(res$predictions)
  lvl <- res$conf_level
  dat <- stats::model.frame(res$model) # calibration (1 = pass) and camera

  # one-tailed p for H1c (high quality > standard): upper tail of z
  p_one <- stats::pnorm(d$statistic, lower.tail = FALSE)

  counts <- function(level) {
    x <- dat$calibration[dat$camera == level]
    list(
      n = length(x),
      failed = sum(x == 0),
      pct_failed = fmt_num(100 * mean(x == 0))
    )
  }
  pass <- function(level) {
    r <- pr[pr$camera == level, ]
    list(
      est = fmt_num(100 * r$estimate),
      ci = fmt_ci(100 * r$conf.low, 100 * r$conf.high, lvl)
    )
  }

  list(
    # CI level and the matching one-tailed alpha (a two-sided 90% CI goes
    # with a one-tailed test at alpha = .05)
    ci_level = round(100 * lvl),
    alpha = sub("^0", "", formatC((1 - lvl) / 2, format = "f", digits = 2)),
    n_total = nrow(dat),
    failed_total = sum(dat$calibration == 0),
    pct_failed_total = fmt_num(100 * mean(dat$calibration == 0)),
    high = c(counts("High quality"), pass = list(pass("High quality"))),
    standard = c(counts("Standard"), pass = list(pass("Standard"))),
    diff = fmt_num(100 * d$estimate), # percentage points, high - standard
    diff_ci = fmt_ci(100 * d$conf.low, 100 * d$conf.high, lvl),
    z = paste("*z* =", fmt_num(d$statistic, 2)),
    p = fmt_p(p_one)
  )
}

# APA: "*b* = -0.09, *z* = -1.99, *p* = .047" for one parametric term
fmt_b <- function(est, z, p) {
  sprintf("*b* = %s, *z* = %s, %s", fmt_num(est, 2), fmt_num(z, 2), fmt_p(p))
}

# APA: "χ^2^(3.28) = 6.84, *p* = .093" for one smooth term (edf in parentheses)
fmt_chi <- function(edf, chi, p) {
  sprintf("$\\chi^2$(%s) = %s, %s", fmt_num(edf, 2), fmt_num(chi, 2), fmt_p(p))
}

# APA: unit after the point estimate, labelled interval without units,
# e.g. "227 ms, 95% HDI [36, 437]"
fmt_onset <- function(med, lo, hi) {
  sprintf("%s ms, 95%% HDI [%s, %s]", fmt_num(med, 0), fmt_num(lo, 0), fmt_num(hi, 0))
}

# Results of the GAMM / onset analyses (H1a, H1b) in Scripts/Expt1/05-analysis.qmd.
# `res` is Output/Expt1/gamm_onset_results.rds.
gamm_results <- function(res) {
  pt <- res$p_table
  pto <- res$p_table_ord
  st <- res$smooth_table
  sto <- res$smooth_table_ord

  smooth <- function(lbl) {
    r <- st[st$label == lbl, ]
    list(edf = fmt_num(r$edf, 2), stat = fmt_chi(r$edf, r$chi_sq, r$p))
  }
  diff_ord <- sto[grepl("camera_ord", rownames(sto)) & grepl("^s\\(time\\)", rownames(sto)), ]

  onset <- function(x, type) {
    sm <- x$summaries[x$summaries$estimate_type == type, ]
    list(
      text = fmt_onset(sm$time_median, sm$time_HDI_lower95, sm$time_HDI_upper95),
      undetected = round(sm$undetected_pct),
      # a difference is reliable when its 95% HDI excludes zero
      excludes_zero = sm$time_HDI_lower95 > 0 || sm$time_HDI_upper95 < 0
    )
  }
  div <- res$divergence

  peak <- function(cam) {
    p <- res$predictions[res$predictions$camera == cam, ]
    i <- which.max(p$predicted_response)
    list(pct = round(100 * p$predicted_response[i]), time = fmt_num(round(p$time[i], -1), 0))
  }

  # Preregistered onset comparison (high minus standard quality): describe
  # it from the 95% HDIs rather than hard-coding significance
  od <- onset(res$unordered$onsets, "comparison of onsets")
  od_ord <- onset(res$ordered$onsets, "comparison of onsets")
  od_med <- res$unordered$onsets$summaries
  od_med <- od_med$time_median[od_med$estimate_type == "comparison of onsets"]
  later <- if (od_med > 0) "high-quality" else "standard-quality"
  hdis <- paste0("(", od$text, ", @fig-gamm D; ordered model: ", od_ord$text, ")")
  onset_diff_sentence <- if (od$excludes_zero && od_ord$excludes_zero) {
    paste0("The ", later, " webcam's onset was reliably later: the 95% HDI of the difference excluded zero in both models ", hdis,
           if (later == "high-quality") ". This is the opposite of the direction predicted by H1b." else ", consistent with H1b.")
  } else if (!od$excludes_zero && !od_ord$excludes_zero) {
    paste0("The ", later, " webcam's onset was later, but the 95% HDI of the difference included zero in both models ", hdis, ".")
  } else {
    paste0("The ", later, " webcam's onset was later; the 95% HDI of the difference ",
           if (od$excludes_zero) "excluded" else "included", " zero in the unordered model but ",
           if (od_ord$excludes_zero) "excluded" else "included", " zero in the ordered model ", hdis, ".")
  }

  list(
    onset_diff_sentence = onset_diff_sentence,
    bin_size = res$bin_size,
    pct_empty_50 = fmt_num(res$pct_empty_50),
    window_audio = fmt_num(res$window + 100, 0),
    window = fmt_num(res$window, 0),
    # start of the last bin (bins are labelled by their start time)
    last_bin = fmt_num(res$window[2] - res$bin_size, 0),
    n_std = as.integer(res$n_participants[["Standard"]]),
    n_hq = as.integer(res$n_participants[["HighQuality"]]),
    rho = fmt_num(res$rho_values[["unordered"]], 2),
    rho_ord = fmt_num(res$rho_values[["ordered"]], 2),
    # parametric terms (unordered model; standard webcam = reference)
    intercept = fmt_b(pt["(Intercept)", 1], pt["(Intercept)", 3], pt["(Intercept)", 4]),
    camera = fmt_b(pt["cameraHighQuality", 1], pt["cameraHighQuality", 3], pt["cameraHighQuality", 4]),
    camera_ord = fmt_b(pto["camera_ordHighQuality", 1], pto["camera_ordHighQuality", 3], pto["camera_ordHighQuality", 4]),
    # one-tailed p for H1a's predicted direction (high quality > standard)
    camera_p_one = fmt_p(stats::pnorm(pt["cameraHighQuality", 3], lower.tail = FALSE)),
    # smooth terms
    smooth_std = smooth("Time smooth: standard webcam"),
    smooth_hq = smooth("Time smooth: high-quality webcam"),
    diff_smooth_ord = fmt_chi(diff_ord$edf, diff_ord$Chi.sq, diff_ord$`p-value`),
    diff_smooth_ord_sentence = if (diff_ord$`p-value` < .05) {
      paste0("The difference smooth for the high-quality webcam was statistically significant, ",
             fmt_chi(diff_ord$edf, diff_ord$Chi.sq, diff_ord$`p-value`),
             ", indicating that the shape of the timecourse differed between webcams.")
    } else {
      paste0("The difference smooth for the high-quality webcam was not statistically significant, ",
             fmt_chi(diff_ord$edf, diff_ord$Chi.sq, diff_ord$`p-value`),
             ", providing no evidence that the shape of the timecourse differed between webcams.")
    },
    peak_std = peak("Standard"),
    peak_hq = peak("HighQuality"),
    # difference curve with simultaneous CIs (unordered model reported,
    # ordered model as a check)
    diff_sim = diff_sim_results(res$diff_simultaneous),
    diff_sim_ord = diff_sim_results(res$diff_simultaneous_ordered),
    # divergence onsets (exploratory; not reported in the manuscript)
    div_std_minus_hq = onset(div[["Unordered TRUE"]], "difference curve onset"),
    div_std_minus_hq_ord = onset(div[["Ordered TRUE"]], "difference curve onset"),
    div_hq_minus_std = onset(div[["Unordered FALSE"]], "difference curve onset"),
    div_hq_minus_std_ord = onset(div[["Ordered FALSE"]], "difference curve onset"),
    # preregistered per-webcam onsets and their difference
    onset_std = onset_simple(res$unordered$onsets, "Standard"),
    onset_hq = onset_simple(res$unordered$onsets, "HighQuality"),
    onset_diff = onset(res$unordered$onsets, "comparison of onsets"),
    onset_diff_ord = onset(res$ordered$onsets, "comparison of onsets"),
    # Cohen's h for the overall proportion of cohort-dominant bins (H1a)
    cohens_h = list(
      text = paste0("Cohen's *h* = ", fmt_num(res$h1a_effect$h, 2), ", ",
                    fmt_ci(res$h1a_effect$ci[1], res$h1a_effect$ci[2], 0.95, 2)),
      p_hq = sub("^0", "", fmt_num(res$h1a_effect$p_hq, 3)),
      p_std = sub("^0", "", fmt_num(res$h1a_effect$p_std, 3))
    )
  )
}

onset_simple <- function(x, level) {
  sm <- x$summaries
  r <- sm[sm$estimate_type == "simple onset" & sm[[2]] == level, ]
  fmt_onset(r$time_median, r$time_HDI_lower95, r$time_HDI_upper95)
}

# Difference curve with simultaneous CIs (res$diff_simultaneous from 05)
diff_sim_results <- function(ds) {
  w <- ds$sig_windows
  windows <- if (nrow(w) == 0) {
    character(0)
  } else {
    # APA: "from 352 to 548 ms" (not "between 352–548 ms")
    sprintf("from %s to %s ms", fmt_num(w$start, 0), fmt_num(w$end, 0))
  }
  list(
    crit = fmt_num(ds$crit, 2),
    n_comparisons = ds$n_comparisons,
    alpha = sub("^0", "", formatC(ds$alpha, format = "f", digits = 3)),
    n_windows = nrow(w),
    windows = paste(windows, collapse = " and "),
    # direction of the first significant window, in words
    direction = if (nrow(w) == 0) NA_character_ else if (w$direction[1] == "Standard > High quality")
      "more cohort-dominant bins with the standard-quality than with the high-quality webcam"
    else
      "more cohort-dominant bins with the high-quality than with the standard-quality webcam"
  )
}

# Participant flow through the exclusions, from
# Data/Expt1/Processed/exclusion_log_final.rds (made by 03-webgazeR.qmd).
exclusion_results <- function(log) {
  steps <- c(
    Calibration = "failed calibration",
    Accuracy = "had overall accuracy below 80%",
    English = "did not learn English before age 4",
    `Sampling rate` = "had a mean sampling rate below 30 Hz",
    `Out of bounds` = "had more than 30% of gaze samples off screen",
    `Too few trials` = "had fewer than 40 usable trials"
  )
  n_by <- function(x) {
    c(hq = sum(x == "HQC"), std = sum(x == "LQC"), total = length(x))
  }
  rec <- n_by(as.character(log$condition))
  fin <- n_by(as.character(log$condition[log$included]))

  used <- names(steps)[names(steps) %in% log$excluded_at]
  parts <- vapply(used, function(st) {
    n <- n_by(as.character(log$condition[log$excluded_at %in% st]))
    sprintf("%d %s (%d high-quality, %d standard-quality)",
            n[["total"]], steps[[st]], n[["hq"]], n[["std"]])
  }, character(1))
  list_text <- if (length(parts) > 1) {
    paste0(paste(parts[-length(parts)], collapse = "; "), "; and ", parts[length(parts)])
  } else parts

  list(
    recruited = rec, final = fin,
    n_excluded = rec[["total"]] - fin[["total"]],
    steps_text = list_text
  )
}
