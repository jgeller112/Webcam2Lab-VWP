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

# Number with fixed decimals
fmt_num <- function(x, digits = 1) {
  sub("^-", "\u2212", formatC(x, format = "f", digits = digits)) # true minus sign
}

# "90% CI [lo, hi]"
fmt_ci <- function(lo, hi, level, digits = 1) {
  sprintf("%d%% CI [%s, %s]", round(100 * level), fmt_num(lo, digits), fmt_num(hi, digits))
}

# Results of the attrition (calibration failure) analysis in
# Scripts/05-analysis.qmd. `res` is Output/Expt1/attrition_results.rds.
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

# "*b* = -0.09; *z* = -1.99; *p* = .047" for one parametric term
fmt_b <- function(est, z, p) {
  sprintf("*b* = %s; *z* = %s; %s", fmt_num(est, 2), fmt_num(z, 2), fmt_p(p))
}

# "χ^2^(3.28) = 6.84; *p* = .093" for one smooth term (edf in parentheses)
fmt_chi <- function(edf, chi, p) {
  sprintf("$\\chi^2$(%s) = %s; %s", fmt_num(edf, 2), fmt_num(chi, 2), fmt_p(p))
}

# "227 [36, 437] ms"
fmt_onset <- function(med, lo, hi) {
  sprintf("%s [%s, %s] ms", fmt_num(med, 0), fmt_num(lo, 0), fmt_num(hi, 0))
}

# Results of the GAMM / onset analyses (H1a, H1b) in Scripts/05-analysis.qmd.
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
      undetected = round(sm$undetected_pct)
    )
  }
  div <- res$divergence

  peak <- function(cam) {
    p <- res$predictions[res$predictions$camera == cam, ]
    i <- which.max(p$predicted_response)
    list(pct = round(100 * p$predicted_response[i]), time = round(p$time[i], -1))
  }

  list(
    bin_size = res$bin_size,
    pct_empty_50 = fmt_num(res$pct_empty_50),
    window_audio = res$window + 100,
    window = res$window,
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
    peak_std = peak("Standard"),
    peak_hq = peak("HighQuality"),
    # difference curve with simultaneous CIs (ordered model)
    diff_sim = diff_sim_results(res$diff_simultaneous),
    # divergence onsets (reported H1b)
    div_std_minus_hq = onset(div[["Unordered TRUE"]], "difference curve onset"),
    div_std_minus_hq_ord = onset(div[["Ordered TRUE"]], "difference curve onset"),
    div_hq_minus_std = onset(div[["Unordered FALSE"]], "difference curve onset"),
    div_hq_minus_std_ord = onset(div[["Ordered FALSE"]], "difference curve onset"),
    # preregistered per-webcam onsets and their difference
    onset_std = onset_simple(res$unordered$onsets, "Standard"),
    onset_hq = onset_simple(res$unordered$onsets, "HighQuality"),
    onset_diff = onset(res$unordered$onsets, "comparison of onsets"),
    onset_diff_ord = onset(res$ordered$onsets, "comparison of onsets")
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
    sprintf("%s–%s ms", fmt_num(w$start, 0), fmt_num(w$end, 0))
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
