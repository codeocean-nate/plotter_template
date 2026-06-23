`%||%` <- function(a, b) if (is.null(a) || (length(a) == 1 && is.na(a))) b else a

DATA_DIR <- "/data"

find_data_files <- function() {
  files <- list.files(DATA_DIR,
                      pattern = "\\.(csv|tsv|txt|rds)$",
                      recursive = TRUE,
                      full.names = TRUE)
  setNames(files, basename(files))
}

load_file <- function(path) {
  ext <- tolower(tools::file_ext(path))
  df <- switch(ext,
    csv = read.csv(path, check.names = FALSE),
    tsv = ,
    txt = read.delim(path, check.names = FALSE),
    rds = {
      obj <- readRDS(path)
      if (is.data.frame(obj)) obj
      else if (is.matrix(obj)) as.data.frame(obj)
      else stop("RDS object is not a data.frame or matrix")
    },
    stop(paste("Unsupported file type:", ext))
  )
  df
}

col_types <- function(df) {
  sapply(df, function(col) {
    if (is.numeric(col))   "numeric"
    else if (is.factor(col) || is.character(col)) "categorical"
    else "other"
  })
}
