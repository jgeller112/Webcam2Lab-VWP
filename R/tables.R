# Table helpers shared by the analysis scripts and the manuscript.
#
# `demo_tab` is a data frame with columns:
#   group  - section heading (e.g. "Age", "Race"); NA for the top "n" row
#   row    - row label within the section
#   ...    - one column per condition plus Total (already formatted strings)
# and an attribute "notes": a character vector of table notes.

# Columns (after `group`, `row`) are the two conditions followed by Total;
# the two condition columns sit under a spanning "Webcam" header.
spanner <- "Webcam"

# Pick the right table engine for the current output format:
# flextable for Word (native, APA-styled .docx table), tinytable otherwise
# (Typst/PDF, HTML).
# `spanner`: header spanning value columns 2-3 (NULL for none).
# `widths`: column widths as proportions of the text width.
demo_table <- function(demo_tab, notes = attr(demo_tab, "notes"),
                       spanner = "Webcam", widths = c(0.52, 0.16, 0.16, 0.16)) {
  to <- knitr::pandoc_to()
  if (!is.null(to) && to %in% c("docx", "odt")) {
    demo_flextable(demo_tab, notes, spanner = spanner, widths = widths)
  } else {
    demo_tinytable(demo_tab, notes, spanner = spanner, widths = widths)
  }
}

# Rows the group headings sit above (named by heading)
group_starts <- function(demo_tab) {
  g <- demo_tab$group
  prev <- dplyr::lag(g)
  starts <- which(!is.na(g) & (is.na(prev) | g != prev))
  stats::setNames(starts, g[starts])
}

demo_tinytable <- function(demo_tab, notes = NULL, spanner = "Webcam",
                           widths = c(0.52, 0.16, 0.16, 0.16)) {
  body <- demo_tab[, setdiff(names(demo_tab), "group")]
  names(body)[1] <- " "

  # Row positions in the finished table, where each heading row inserted by
  # group_tt() shifts the rows below it down by one
  starts <- group_starts(demo_tab)
  shown_at <- seq_len(nrow(demo_tab)) + vapply(
    seq_len(nrow(demo_tab)), function(k) sum(starts <= k), integer(1)
  )
  indent_rows <- shown_at[!is.na(demo_tab$group)]

  note <- if (length(notes)) list(paste("Note.", paste(notes, collapse = " ")))

  tinytable::tt(
    body,
    width = widths,
    notes = note
  ) |>
    tinytable::group_tt(
      i = as.list(starts),
      j = if (!is.null(spanner)) stats::setNames(list(2:3), spanner)
    ) |>
    tinytable::style_tt(i = "groupi", bold = TRUE) |>
    # indent rows that sit under a section heading
    tinytable::style_tt(i = indent_rows, j = 1, indent = 1) |>
    tinytable::style_tt(j = 1, align = "l") |>
    tinytable::style_tt(j = 2:ncol(body), align = "c")
}

demo_flextable <- function(demo_tab, notes = NULL, spanner = "Webcam",
                           widths = c(0.52, 0.16, 0.16, 0.16)) {
  value_cols <- setdiff(names(demo_tab), c("group", "row"))

  # Insert a heading row above each group (label in the first column,
  # blank values) so Word shows the sections as bold rows
  starts <- group_starts(demo_tab)
  rows <- list()
  heading <- logical(0) # row is a section heading
  in_group <- logical(0) # row sits inside a section (gets indented)
  for (k in seq_len(nrow(demo_tab))) {
    if (k %in% starts) {
      blank <- as.list(stats::setNames(rep("", length(value_cols)), value_cols))
      rows[[length(rows) + 1]] <- c(list(row = demo_tab$group[k]), blank)
      heading <- c(heading, TRUE)
      in_group <- c(in_group, FALSE)
    }
    rows[[length(rows) + 1]] <- as.list(demo_tab[k, c("row", value_cols)])
    heading <- c(heading, FALSE)
    in_group <- c(in_group, !is.na(demo_tab$group[k]))
  }
  body <- dplyr::bind_rows(lapply(rows, tibble::as_tibble))

  ft <- flextable::flextable(body) |>
    flextable::set_header_labels(row = "")
  if (!is.null(spanner)) {
    ft <- flextable::add_header_row(
      ft, values = c("", spanner, rep("", length(value_cols) - 2)),
      colwidths = c(1, 2, rep(1, length(value_cols) - 2))
    )
  }
  ft <- ft |>
    flextable::theme_apa() |>
    # theme_apa double-spaces; single-space so the table fits on a page
    flextable::line_spacing(space = 1, part = "all") |>
    flextable::padding(padding.top = 2, padding.bottom = 2, part = "all") |>
    flextable::bold(i = which(heading), j = 1) |>
    flextable::padding(i = which(in_group), j = 1, padding.left = 14) |>
    flextable::align(j = 1, align = "left", part = "all") |>
    flextable::align(j = -1, align = "center", part = "all")

  if (length(notes)) {
    # APA style: one note paragraph, starting with an italic "Note."
    ft <- flextable::add_footer_lines(ft, "") |>
      flextable::compose(
        i = 1, j = 1, part = "footer",
        value = flextable::as_paragraph(
          flextable::as_i("Note. "), paste(notes, collapse = " ")
        )
      ) |>
      flextable::fontsize(size = 10, part = "footer") |>
      flextable::align(align = "left", part = "footer")
  }

  if (!is.null(spanner)) {
    ft <- flextable::hline(ft, i = 1, j = 2:3, part = "header",
                           border = officer::fp_border(width = 0.75))
  }
  ft <- flextable::set_table_properties(ft, layout = "fixed")
  for (j in seq_along(widths)) ft <- flextable::width(ft, j = j, width = 6.4 * widths[j])
  ft
}

# A simple APA-style table (no row groups) for the manuscript: flextable for
# Word, tinytable otherwise. `note` is one string (printed after "Note.").
# `subhead_rows` are body rows styled as a mid-table header (bold, ruled).
apa_table <- function(df, note = NULL, digits = 3, widths = NULL, subhead_rows = NULL) {
  to <- knitr::pandoc_to()
  if (!is.null(to) && to %in% c("docx", "odt")) {
    ft <- flextable::flextable(df) |>
      flextable::theme_apa() |>
      flextable::line_spacing(space = 1, part = "all") |>
      flextable::padding(padding.top = 2, padding.bottom = 2, part = "all") |>
      flextable::align(j = 1, align = "left", part = "all") |>
      flextable::align(j = -1, align = "center", part = "all")
    if (length(subhead_rows)) {
      rule <- officer::fp_border(color = "black", width = 1)
      ft <- flextable::bold(ft, i = subhead_rows, part = "body") |>
        flextable::hline(i = subhead_rows, border = rule, part = "body") |>
        flextable::hline(i = subhead_rows - 1, border = rule, part = "body")
    }
    if (!is.null(note)) {
      ft <- flextable::add_footer_lines(ft, "") |>
        flextable::compose(
          i = 1, j = 1, part = "footer",
          value = flextable::as_paragraph(flextable::as_i("Note. "), note)
        ) |>
        flextable::fontsize(size = 10, part = "footer") |>
        flextable::align(align = "left", part = "footer")
    }
    if (!is.null(widths)) {
      # widths are proportions of a 6.5-inch text block
      ft <- flextable::set_table_properties(ft, layout = "fixed")
      for (j in seq_along(widths)) ft <- flextable::width(ft, j = j, width = 6.5 * widths[j])
    } else {
      ft <- flextable::set_table_properties(ft, layout = "autofit")
    }
    return(ft)
  }
  tt <- tinytable::tt(
    df,
    width = widths,
    notes = if (!is.null(note)) list(paste("Note.", note))
  ) |>
    tinytable::style_tt(j = 1, align = "l") |>
    tinytable::style_tt(j = 2:ncol(df), align = "c")
  if (length(subhead_rows)) {
    tt <- tinytable::style_tt(tt, i = subhead_rows, bold = TRUE, line = "tb")
  }
  tt
}

# Smooth-term table for the GAMM (`res$smooth_table` from 05-analysis)
smooth_term_table <- function(res) {
  st <- res$smooth_table
  df <- data.frame(
    Term = st$label,
    edf = formatC(st$edf, format = "f", digits = 3),
    `Ref. df` = formatC(st$ref_df, format = "f", digits = 3),
    `Chi-sq` = formatC(st$chi_sq, format = "f", digits = 3),
    `p-value` = ifelse(st$p < .001, "< .001", sub("^0", "", sprintf("%.3f", st$p))),
    check.names = FALSE
  )
  apa_table(
    df,
    note = paste(
      "Estimates of smooth terms from a binomial GAMM fitted to counts of",
      "cohort-dominant time bins. Smooths are reported with their effective",
      "degrees of freedom (edf), reference degrees of freedom (Ref. df),",
      "chi-square values, and p-values. mgcv model formula:",
      "cbind(cohort_looks, all_looks - cohort_looks) ~ 1 + camera +",
      "s(time, by = camera) + s(participant, by = camera, bs = \"re\") +",
      "s(time, participant, by = camera, bs = \"re\")."
    ),
    widths = c(0.46, 0.13, 0.13, 0.14, 0.14)
  )
}

# ---- GAMM model tables ---------------------------------------------------

# Readable labels for the GAMM terms
gamm_term_label <- function(term) {
  hq <- grepl("HighQuality", term)
  ord <- grepl("camera_ord", term)
  dplyr::case_when(
    term == "(Intercept)" ~ "Intercept (standard webcam)",
    grepl("^camera", term) ~ "Camera: high quality \u2212 standard",
    # unordered model: one smooth per webcam
    grepl("^s\\(time\\):camera", term) & !ord & hq ~ "Time smooth: high-quality webcam",
    grepl("^s\\(time\\):camera", term) & !ord ~ "Time smooth: standard webcam",
    grepl("^s\\(participant\\):camera", term) & !ord & hq ~ "Participant random intercepts: high-quality webcam",
    grepl("^s\\(participant\\):camera", term) & !ord ~ "Participant random intercepts: standard webcam",
    grepl("^s\\(time,participant\\):camera", term) & !ord & hq ~ "Random slopes for time: high-quality webcam",
    grepl("^s\\(time,participant\\):camera", term) & !ord ~ "Random slopes for time: standard webcam",
    # ordered model: reference smooth + difference smooths
    term == "s(time)" ~ "Time smooth: standard webcam (reference)",
    grepl("^s\\(time\\):camera_ord", term) ~ "Difference smooth: high quality \u2212 standard",
    term == "s(participant)" ~ "Participant random intercepts",
    grepl("^s\\(participant\\):camera_ord", term) ~ "Participant random intercepts: high-quality difference",
    term %in% c("s(participant,time)", "s(time,participant)") ~ "Random slopes for time",
    grepl("^s\\((participant,time|time,participant)\\):camera_ord", term) ~ "Random slopes for time: high-quality difference",
    TRUE ~ term
  )
}

fmt_cell <- function(x, digits = 3) {
  sub("^-", "\u2212", formatC(x, format = "f", digits = digits))
}
fmt_pcell <- function(p) ifelse(p < .001, "< .001", sub("^0", "", sprintf("%.3f", p)))

# Parametric (b, SE, z, p) and smooth (edf, Ref. df, chi-sq, p) terms of one
# GAMM as an APA table. `res` is Output/Expt1/gamm_onset_results.rds; `model`
# is "unordered" or "ordered".
gamm_model_table <- function(res, model = c("unordered", "ordered")) {
  model <- match.arg(model)
  pt <- if (model == "unordered") res$p_table else res$p_table_ord
  st <- if (model == "unordered") res$unordered_s_table else res$smooth_table_ord

  cols <- c("Term", "c2", "c3", "c4", "p")
  ptab <- data.frame(
    Term = gamm_term_label(rownames(pt)),
    c2 = fmt_cell(pt[, "Estimate"]),
    c3 = fmt_cell(pt[, "Std. Error"]),
    c4 = fmt_cell(pt[, "z value"]),
    p = fmt_pcell(pt[, "Pr(>|z|)"])
  )
  stab <- data.frame(
    Term = gamm_term_label(rownames(st)),
    c2 = fmt_cell(st[, "edf"]),
    c3 = fmt_cell(st[, "Ref.df"]),
    c4 = fmt_cell(st[, "Chi.sq"]),
    p = fmt_pcell(st[, "p-value"])
  )

  # Random-effect terms shrunk to (essentially) zero variance: mgcv's test for
  # bs = "re" terms is unreliable at that boundary, so no p-value is shown
  shrunk <- grepl("participant", rownames(st)) & st[, "edf"] < 0.001
  stab$p[shrunk] <- "\u2014"

  # The table header labels the parametric block; a mid-table header row
  # labels the smooth block
  smooth_head <- data.frame(Term = "Smooth terms", c2 = "edf", c3 = "Ref. df",
                            c4 = "\u03c7\u00b2", p = "p")
  tab <- rbind(ptab, smooth_head, stab)
  names(tab) <- c("Parametric terms", "b", "SE", "z", "p")
  subhead <- nrow(ptab) + 1

  formula_txt <- if (model == "unordered") {
    paste("cbind(cohort_looks, all_looks \u2212 cohort_looks) ~ 1 + camera +",
          "s(time, by = camera) + s(participant, by = camera, bs = \"re\") +",
          "s(time, participant, by = camera, bs = \"re\")")
  } else {
    paste("cbind(cohort_looks, all_looks \u2212 cohort_looks) ~ 1 + camera_ord +",
          "s(time) + s(time, by = camera_ord) + s(participant, bs = \"re\") +",
          "s(participant, by = camera_ord, bs = \"re\") + s(participant, time, bs = \"re\") +",
          "s(participant, time, by = camera_ord, bs = \"re\")")
  }
  coding <- if (model == "unordered") {
    "Camera is treatment-coded (standard webcam = reference); each webcam has its own time smooth."
  } else {
    paste("Camera is an ordered factor: the standard webcam's time smooth is the reference,",
          "and the high-quality terms are differences from it.")
  }
  note <- paste(
    "Estimates from a binomial GAMM fitted to counts of",
    "cohort-dominant time bins, with an AR(1) error model.", coding,
    "Parametric terms are reported as log-odds estimates (b) with standard errors (SE),",
    "z-values, and p-values; smooth terms are reported with their effective degrees",
    "of freedom (edf), reference degrees of freedom (Ref. df), \u03c7\u00b2-values, and p-values.",
    paste0("mgcv model formula: ", formula_txt, "."),
    if (any(shrunk)) paste(
      "\u2014 = random-effect variance estimated at zero (edf < 0.001); the test",
      "for such terms is not interpretable, so no p-value is reported."
    )
  )

  apa_table(tab, note = note, widths = c(0.48, 0.13, 0.13, 0.13, 0.13),
            subhead_rows = subhead)
}
