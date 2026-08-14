#!/usr/bin/env Rscript
# Headless validation: proves the environment, data loading, and every core
# output work without launching the Shiny server. Run via /code/run.
# Contract: write artifacts to /results, print "BUILD SUCCESS" only if
# everything passed, stop() (non-zero exit) otherwise.

suppressPackageStartupMessages({
  library(shiny)
  library(shinydashboard)
  library(dplyr)
  library(DT)
  library(plotly)   # hard-depends on htmlwidgets, used below via ::
})

source("/code/helpers/data_utils.R")
source("/code/helpers/plot_utils.R")

# 1. App code parses (catches syntax errors without starting a server)
invisible(parse("/code/app.R"))
invisible(parse("/code/ui.R"))
invisible(parse("/code/server.R"))
cat("App code parses cleanly\n")

# 2. Data discovery + loading (attached /data assets, else bundled examples).
# The listing below is deliberate: the run log doubles as data inspection —
# it shows exactly which files and columns the app sees.
files <- find_data_files()
if (length(files) == 0) stop("No data files found in /data or /code/example_data")
cat("Discovered data files:\n")
for (f in files) cat("  ", f, "\n", sep = "")
df <- load_file(files[[1]])
cat("Loaded ", names(files)[1], ": ", nrow(df), " rows x ", ncol(df), " cols\n", sep = "")

types <- col_types(df)
cat("Columns:\n")
for (nm in names(types)) cat("  ", nm, " (", types[[nm]], ")\n", sep = "")

# 3. Every core output builds on the loaded data
num_cols <- names(types[types == "numeric"])
if (length(num_cols) < 2) stop("Validation data needs at least two numeric columns")

vp <- list(x_var = num_cols[1], y_var = num_cols[2],
           plot_type = "scatter",
           dist_var = num_cols[1], dist_type = "histogram")

main_plot <- build_main_plot(df, vp)
dist_plot <- build_dist_plot(df, vp)

# 4. Artifacts to /results
# saveWidget only cleans up its dependency dir when saving into the cwd
# (htmlwidgets#296), so save by basename from inside the target directory.
save_widget_to <- function(w, path) {
  owd <- setwd(dirname(path)); on.exit(setwd(owd), add = TRUE)
  htmlwidgets::saveWidget(w, basename(path), selfcontained = TRUE)
}

dir.create("/results", showWarnings = FALSE)
save_widget_to(main_plot, "/results/main_plot.html")
save_widget_to(dist_plot, "/results/dist_plot.html")
write.csv(head(df, 100), "/results/data_preview.csv", row.names = FALSE)

cat("BUILD SUCCESS\n")
