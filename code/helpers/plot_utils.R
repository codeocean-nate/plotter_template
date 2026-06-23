build_umap_plot <- function(app_data, vp) {
  meta <- app_data$meta
  expr <- app_data$expr

  color_by    <- vp$color_by    %||% "seurat_clusters"
  point_size  <- vp$point_size  %||% 3
  point_alpha <- vp$point_alpha %||% 0.7
  scheme      <- vp$color_scheme %||% "viridis"

  # Filter clusters
  if (!is.null(vp$show_clusters) && length(vp$show_clusters) > 0) {
    meta <- meta[as.character(meta$seurat_clusters) %in% vp$show_clusters, ]
  }

  # Axes
  if (!is.null(vp$main_reduction) && vp$main_reduction == "pca") {
    xcol <- "PC_1"; ycol <- "PC_2"; xlab <- "PC 1"; ylab <- "PC 2"
  } else {
    xcol <- "UMAP_1"; ycol <- "UMAP_2"; xlab <- "UMAP 1"; ylab <- "UMAP 2"
  }

  # Color column
  is_continuous <- FALSE
  color_title   <- color_by

  if (color_by == "gene_expression") {
    gene <- vp$selected_gene
    if (!is.null(gene) && !is.null(expr) && gene %in% rownames(expr)) {
      gv <- as.numeric(expr[gene, ])
      names(gv) <- colnames(expr)
      meta$color_val <- gv[match(meta$cell_barcode, names(gv))]
      meta$color_val[is.na(meta$color_val)] <- 0
      color_title  <- paste(gene, "expr")
      is_continuous <- TRUE
    } else {
      meta$color_val <- 0
      color_title <- if (!is.null(gene)) paste(gene, "(not in HVGs)") else "gene_expression"
      is_continuous <- TRUE
    }
  } else if (color_by %in% names(meta)) {
    meta$color_val <- meta[[color_by]]
    is_continuous  <- is.numeric(meta$color_val) && !is.factor(meta$color_val)
  } else {
    meta$color_val <- meta$seurat_clusters
    is_continuous  <- FALSE
  }

  hover <- paste0(
    "Cell: ", meta$cell_barcode,
    "<br>Cluster: ", meta$seurat_clusters,
    "<br>", color_title, ": ",
    if (is_continuous) round(meta$color_val, 3) else meta$color_val
  )

  if (is_continuous) {
    cs <- switch(scheme,
      viridis = "Viridis", plasma = "Plasma", magma = "Magma",
      Blues = "Blues", RdBu = "RdBu", "Viridis"
    )
    p <- plot_ly(
      data = meta, x = ~get(xcol), y = ~get(ycol),
      type = "scatter", mode = "markers",
      marker = list(
        color     = ~color_val,
        size      = point_size,
        opacity   = point_alpha,
        colorscale = cs,
        colorbar   = list(title = color_title),
        showscale  = TRUE
      ),
      text = hover, hoverinfo = "text"
    )
  } else {
    p <- plot_ly(
      data = meta, x = ~get(xcol), y = ~get(ycol),
      color = ~as.character(color_val),
      type = "scatter", mode = "markers",
      marker = list(size = point_size, opacity = point_alpha),
      text = hover, hoverinfo = "text"
    )
  }

  p %>% layout(
    xaxis = list(title = xlab, zeroline = FALSE, showgrid = FALSE),
    yaxis = list(title = ylab, zeroline = FALSE, showgrid = FALSE),
    paper_bgcolor = "rgba(0,0,0,0)",
    plot_bgcolor  = "rgba(248,249,250,1)",
    legend = list(title = list(text = color_title))
  )
}

build_expression_plot <- function(app_data, vp) {
  meta <- app_data$meta
  expr <- app_data$expr
  gene <- vp$expr_gene

  if (is.null(gene) || nchar(gene) == 0 || is.null(expr) || !gene %in% rownames(expr)) {
    return(NULL)
  }

  gv <- as.numeric(expr[gene, ])
  df <- data.frame(
    cluster    = factor(meta$seurat_clusters[match(colnames(expr), meta$cell_barcode)]),
    expression = gv
  )
  df <- df[!is.na(df$cluster), ]

  plot_type <- vp$expr_plot_type %||% "violin"

  if (plot_type == "violin") {
    plot_ly(df, x = ~cluster, y = ~expression, type = "violin",
            box = list(visible = TRUE), meanline = list(visible = TRUE)) %>%
      layout(title = paste0(gene, " — expression by cluster"),
             xaxis = list(title = "Cluster"),
             yaxis = list(title = "Log-norm expression"),
             showlegend = FALSE)
  } else if (plot_type == "box") {
    plot_ly(df, x = ~cluster, y = ~expression, type = "box") %>%
      layout(title = paste0(gene, " — expression by cluster"),
             xaxis = list(title = "Cluster"),
             yaxis = list(title = "Log-norm expression"),
             showlegend = FALSE)
  } else {
    df_sum <- df %>%
      dplyr::group_by(cluster) %>%
      dplyr::summarise(
        mean_expr = mean(expression),
        pct_expr  = mean(expression > 0),
        .groups   = "drop"
      )
    plot_ly(df_sum,
            x = ~cluster, y = ~mean_expr,
            size = ~(pct_expr * 30 + 3),
            color = ~mean_expr,
            colorscale = "Viridis",
            type = "scatter", mode = "markers",
            text = ~paste0("Cluster: ", cluster,
                           "<br>Mean expr: ", round(mean_expr, 3),
                           "<br>% expressing: ", round(pct_expr * 100, 1), "%"),
            hoverinfo = "text") %>%
      layout(title = paste0(gene, " — dot plot"),
             xaxis = list(title = "Cluster"),
             yaxis = list(title = "Mean expression"))
  }
}

build_qc_plot <- function(app_data) {
  meta <- app_data$meta

  p1 <- plot_ly(meta, x = ~seurat_clusters, y = ~nCount_RNA,  type = "violin",
                box = list(visible = TRUE), meanline = list(visible = TRUE),
                name = "nCount_RNA")
  p2 <- plot_ly(meta, x = ~seurat_clusters, y = ~nFeature_RNA, type = "violin",
                box = list(visible = TRUE), meanline = list(visible = TRUE),
                name = "nFeature_RNA")
  p3 <- plot_ly(meta, x = ~seurat_clusters, y = ~percent.mt,   type = "violin",
                box = list(visible = TRUE), meanline = list(visible = TRUE),
                name = "% Mito")

  subplot(p1, p2, p3, nrows = 3, shareX = TRUE, titleY = TRUE) %>%
    layout(
      title       = "QC Metrics by Cluster",
      xaxis3      = list(title = "Cluster"),
      showlegend  = FALSE
    )
}

build_var_feat_plot <- function(app_data) {
  vf <- app_data$var_feats
  if (is.null(vf)) return(NULL)

  vf$is_variable <- as.logical(vf$is_variable)
  top_genes <- head(vf[vf$is_variable, ], 20)

  plot_ly(vf,
          x = ~mean, y = ~variance.standardized,
          type = "scatter", mode = "markers",
          color = ~is_variable,
          colors = c("grey70", "#E41A1C"),
          marker = list(size = 4, opacity = 0.6),
          text     = ~ifelse(gene %in% top_genes$gene, gene, ""),
          hovertext = ~paste0(gene,
                              "<br>Mean: ", round(mean, 4),
                              "<br>Std. variance: ", round(variance.standardized, 3)),
          hoverinfo = "text") %>%
    layout(
      title  = "Highly Variable Genes",
      xaxis  = list(title = "Average expression"),
      yaxis  = list(title = "Standardized variance"),
      legend = list(title = list(text = "HVG"))
    )
}
