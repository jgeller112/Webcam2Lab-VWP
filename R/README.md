# R

Helper functions used by the scripts, the manuscript, and the {targets}
pipeline. They are tracked by the pipeline, so editing one re-runs the steps
that use it.

| File | Functions | Used by |
|---|---|---|
| `pipeline.R` | `render_step(qmd, outputs, ...)`: renders one script to HTML and returns the files it wrote, so {targets} can track them. `render_manuscript(qmd, ...)`: renders the manuscript in every format set in `_quarto.yml`. | `_targets.R` |
| `tables.R` | `demo_table(demo_tab)`: prints the demographics table with the right engine for the output format: a flextable (APA style) for Word, a tinytable for PDF/HTML. `demo_flextable()` and `demo_tinytable()` build each version directly. | `Scripts/Expt1/04-demographics-exclusions.qmd`, manuscript |
| `report.R` | `attrition_results(res)`: formats the attrition results (counts, pass rates with CIs, difference, *z*, one-tailed *p*, CI level, α) as text for inline R code in the manuscript. `fmt_p()`, `fmt_num()`, `fmt_ci()`: APA number formatting. | `Scripts/Expt1/05-analysis.qmd`, manuscript |

## Using the results in the manuscript

```r
source(here::here("R", "report.R"))
att <- attrition_results(readRDS(here::here("Output", "Expt1", "attrition_results.rds")))
```

Then in the text, e.g. `` `r att$diff` `` percentage points,
`` `r att$diff_ci` ``, `` `r att$z` ``, `` `r att$p` ``. Run
`str(att)` (or see the end of `Scripts/Expt1/05-analysis.html`) for every
available value.
