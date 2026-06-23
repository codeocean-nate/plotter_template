CLAUDE_API_URL <- "https://api.anthropic.com/v1/messages"
CLAUDE_MODEL   <- "claude-haiku-4-5-20251001"

SYSTEM_PROMPT <- 'You are a visualization assistant for an interactive scRNA-seq PBMC 3k explorer.
Your ONLY job is to modify how data is visualized — you cannot load new data or change analysis.

Dataset context:
- 2638 human PBMCs, 10x Genomics, processed with Seurat v5.5.0
- 9 clusters (0-8) at resolution 0.5
- 2000 highly variable genes (HVGs) with log-normalized expression
- Per-cell metadata: UMAP_1/UMAP_2, PC_1-PC_10, seurat_clusters, nCount_RNA, nFeature_RNA, percent.mt
- Marker genes per cluster from FindAllMarkers

Respond ONLY with a JSON object. No other text, no markdown fences.
Available fields (all optional; only include what changes):

{
  "color_by": "seurat_clusters" | "nCount_RNA" | "nFeature_RNA" | "percent.mt" | "gene_expression" | "PC_1" | "PC_2" | "PC_3" | "PC_4" | "PC_5",
  "selected_gene": "<GENE_NAME>",
  "color_scheme": "viridis" | "plasma" | "magma" | "Blues" | "RdBu",
  "point_size": <1-10>,
  "point_alpha": <0.1-1.0>,
  "show_clusters": ["0","1",...] | null,
  "main_reduction": "umap" | "pca",
  "expr_gene": "<GENE_NAME>",
  "expr_plot_type": "violin" | "box" | "dot",
  "marker_cluster": "all" | "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8",
  "message": "<2-sentence description of change>"
}

Key rules:
- For gene coloring: set color_by="gene_expression" AND selected_gene=<GENE>
- Gene names are CASE-SENSITIVE (CD3D not cd3d)
- null for show_clusters means show all
- Common markers: T cells=CD3D/CD3E, B cells=MS4A1/CD79A, NK=GNLY/NKG7, Mono=CD14/LYZ/S100A8, DC=FCER1A
- If asked about something outside visualization, set only "message" explaining why'

build_state_summary <- function(vp) {
  paste0(
    "Current visualization state:\n",
    "- Main plot: ", vp$main_reduction %||% "umap", " colored by ", vp$color_by %||% "seurat_clusters", "\n",
    if (!is.null(vp$selected_gene)) paste0("- Selected gene for color: ", vp$selected_gene, "\n"),
    "- Point size: ", vp$point_size %||% 3, ", opacity: ", vp$point_alpha %||% 0.7, "\n",
    "- Color scheme: ", vp$color_scheme %||% "viridis", "\n",
    if (!is.null(vp$show_clusters))
      paste0("- Visible clusters: ", paste(vp$show_clusters, collapse=", "), "\n")
    else
      "- Visible clusters: all\n",
    "- Expression tab: gene=", vp$expr_gene %||% "none", ", type=", vp$expr_plot_type %||% "violin", "\n",
    "- Markers tab: cluster=", vp$marker_cluster %||% "all"
  )
}

call_claude_api <- function(messages, vp) {
  api_key <- Sys.getenv("ANTHROPIC_API_KEY")
  if (nchar(api_key) == 0) {
    return(list(
      message = "ANTHROPIC_API_KEY is not set. Add it as a Code Ocean secret to enable chat.",
      error = TRUE
    ))
  }

  system_full <- paste0(SYSTEM_PROMPT, "\n\n", build_state_summary(vp))

  payload <- jsonlite::toJSON(list(
    model    = CLAUDE_MODEL,
    max_tokens = 512,
    system   = system_full,
    messages = messages
  ), auto_unbox = TRUE)

  resp <- tryCatch(
    httr::POST(
      url  = CLAUDE_API_URL,
      httr::add_headers(
        "x-api-key"         = api_key,
        "anthropic-version" = "2023-06-01",
        "content-type"      = "application/json"
      ),
      body   = payload,
      encode = "raw"
    ),
    error = function(e) list(error = paste("Network error:", e$message))
  )

  if (!inherits(resp, "response")) {
    return(list(message = resp$error %||% "Unknown network error.", error = TRUE))
  }

  if (httr::http_error(resp)) {
    body <- httr::content(resp, as = "parsed")
    msg  <- body$error$message %||% httr::http_status(resp)$message
    return(list(message = paste("API error:", msg), error = TRUE))
  }

  text <- httr::content(resp, as = "parsed")$content[[1]]$text

  # Strip any accidental markdown fences
  text <- gsub("^```(?:json)?\\s*|\\s*```$", "", trimws(text), perl = TRUE)

  tryCatch({
    params <- jsonlite::fromJSON(text)
    if (is.null(params$message)) params$message <- "Visualization updated."
    params
  }, error = function(e) {
    list(message = paste("Couldn't parse response:", text), error = TRUE)
  })
}
