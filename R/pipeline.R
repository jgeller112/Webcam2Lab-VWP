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
  quarto::quarto_render(qmd, quiet = TRUE)
  stem <- tools::file_path_sans_ext(qmd)
  outs <- paste0(stem, c(".pdf", ".docx", ".html"))
  outs[file.exists(outs)]
}
