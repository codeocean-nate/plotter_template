DATA_DIR <- "/data/seurat_results"

`%||%` <- function(a, b) if (is.null(a) || (length(a) == 1 && is.na(a))) b else a

load_app_data <- function() {
  meta_path      <- file.path(DATA_DIR, "cell_metadata.csv")
  markers_path   <- file.path(DATA_DIR, "cluster_markers.csv")
  expr_path      <- file.path(DATA_DIR, "norm_expr_hvg.rds")
  var_feats_path <- file.path(DATA_DIR, "variable_features.csv")

  if (!file.exists(meta_path)) {
    return(list(
      meta = NULL, markers = NULL, expr = NULL, var_feats = NULL,
      error = paste0("Data not found at ", DATA_DIR,
                     ". Please attach the seurat-pbmc3k-processed-objects data asset.")
    ))
  }

  meta <- read.csv(meta_path, check.names = FALSE)
  meta$seurat_clusters <- factor(meta$seurat_clusters)

  markers <- if (file.exists(markers_path)) {
    m <- read.csv(markers_path, check.names = FALSE)
    m$cluster <- as.character(m$cluster)
    m
  } else NULL

  expr <- if (file.exists(expr_path)) readRDS(expr_path) else NULL

  var_feats <- if (file.exists(var_feats_path)) {
    read.csv(var_feats_path, check.names = FALSE)
  } else NULL

  list(meta = meta, markers = markers, expr = expr, var_feats = var_feats, error = NULL)
}
