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
  library(plotly)
  library(htmlwidgets)
})

source("/code/helpers/data_utils.R")
source("/code/helpers/plot_utils.R")

# 1. App code parses (catches syntax errors without starting a server)
invisible(parse("/code/app.R"))
invisible(parse("/code/ui.R"))
invisible(parse("/code/server.R"))
cat("App code parses cleanly\n")

# 2. Data discovery + loading (attached /data assets, else bundled examples)
files <- find_data_files()
if (length(files) == 0) stop("No data files found in /data or /code/example_data")
df <- load_file(files[[1]])
cat("Loaded ", names(files)[1], ": ", nrow(df), " rows x ", ncol(df), " cols\n", sep = "")

# 3. Every core output builds on the loaded data
types <- col_types(df)
num_cols <- names(types[types == "numeric"])
if (length(num_cols) < 2) stop("Validation data needs at least two numeric columns")

vp <- list(x_var = num_cols[1], y_var = num_cols[2],
           plot_type = "scatter",
           dist_var = num_cols[1], dist_type = "histogram")

main_plot <- build_main_plot(df, vp)
dist_plot <- build_dist_plot(df, vp)

# 4. Artifacts to /results
dir.create("/results", showWarnings = FALSE)
saveWidget(main_plot, "/results/main_plot.html", selfcontained = TRUE)
saveWidget(dist_plot, "/results/dist_plot.html", selfcontained = TRUE)
write.csv(head(df, 100), "/results/data_preview.csv", row.names = FALSE)

cat("BUILD SUCCESS\n")
