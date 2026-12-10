#need this to set path to nix for some reason
# Sys.setenv(PATH = paste("/nix/var/nix/profiles/default/bin", Sys.getenv("PATH"), sep=":"))

required_packages = c(
  "tidyverse",
  "mgcv",
  "tidygam",
  "quarto",
  "tinytable",
  "marginaleffects",
  "easystats",
  "scales",
  "tidybayes",
  "webshot2",
  "here",
  "itsadug",
  "ggokabeito",
  "patchwork",
  "cowplot",
  "collapse",
  "transformr",
  "ggrain",
  "glmmTMB",
  "targets",
  "visNetwork",
  "janitor",
  "knitr",
  "flextable",
  "officer"
)

library(rix)

rix(
  date = "2026-12-07",
  r_pkgs = required_packages,
  system_pkgs = c(
    "quarto",
    "git",
    "pandoc",
    "typst",
    "stanc",
    "tbb",
    "gettext",
    "libintl"
  ),
  git_pkgs = list(
    list(
      package_name = "onsets",
      repo_url = "https://gitlab.com/jlverissimo/onsets",
      commit = "184858760cd63fb039c74492ad8f85bb0465e80a"
    ),
    list(
      package_name = "webgazeR",
      repo_url = "https://github.com/jgeller112/webgazeR",
      commit = "6cc1678bc31461896d62e9493fc1d1b8d57ec108" # v0.10.6
    )
  ),
  tex_pkgs = c(
    "amsmath",
    "ninecolors",
    "apa7",
    "scalerel",
    "threeparttable",
    "threeparttablex",
    "endfloat",
    "environ",
    "multirow",
    "tcolorbox",
    "pdfcol",
    "tikzfill",
    "fontawesome5",
    "framed",
    "newtx",
    "fontaxes",
    "xstring",
    "wrapfig",
    "tabularray",
    "siunitx",
    "fvextra",
    "geometry",
    "setspace",
    "fancyvrb",
    "anyfontsize"
  ),
  ide = "positron",
  project_path = ".",
  overwrite = TRUE
)
