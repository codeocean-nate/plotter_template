suppressPackageStartupMessages({
  library(shiny)
  library(shinyjs)
  library(dplyr)
  library(DT)
  library(plotly)
  library(jsonlite)
  library(httr)
  library(Matrix)
})

source("/code/helpers/data_utils.R")
source("/code/helpers/plot_utils.R")
source("/code/helpers/claude_chat.R")

server <- function(input, output, session) {

  # Load data once
  app_data <- reactive({
    load_app_data()
  })

  data_loaded <- reactive({
    d <- app_data()
    !is.null(d$meta)
  })

  # Central visualization state — driven by sidebar controls OR Claude chat
  vp <- reactiveValues(
    color_by        = "seurat_clusters",
    selected_gene   = NULL,
    color_scheme    = "viridis",
    point_size      = 3,
    point_alpha     = 0.7,
    show_clusters   = NULL,
    main_reduction  = "umap",
    expr_gene       = NULL,
    expr_plot_type  = "violin",
    marker_cluster  = "all"
  )

  # Chat conversation history: list of {role, content}
  chat_history <- reactiveVal(list())

  # --- On data load: populate dynamic inputs ---

  observe({
    d <- app_data(); req(d$expr)
    genes <- sort(rownames(d$expr))
    updateSelectizeInput(session, "gene_selector",      choices = genes, server = TRUE)
    updateSelectizeInput(session, "expr_gene_selector", choices = genes, server = TRUE)
  })

  observe({
    d <- app_data(); req(d$meta)
    clusters <- levels(d$meta$seurat_clusters)
    updateCheckboxGroupInput(session, "cluster_filter",
                             choices = clusters, selected = clusters)
    updateSelectInput(session, "marker_cluster_filter",
                      choices = c("All" = "all", clusters), selected = "all")
  })

  # --- Sidebar → vp (user-driven changes) ---

  observeEvent(input$main_reduction,      { vp$main_reduction  <- input$main_reduction },      ignoreInit = TRUE)
  observeEvent(input$color_by,            { vp$color_by        <- input$color_by },             ignoreInit = TRUE)
  observeEvent(input$gene_selector,       { if (nchar(input$gene_selector %||% "") > 0) vp$selected_gene <- input$gene_selector }, ignoreInit = TRUE)
  observeEvent(input$color_scheme,        { vp$color_scheme    <- input$color_scheme },         ignoreInit = TRUE)
  observeEvent(input$point_size,          { vp$point_size      <- input$point_size },           ignoreInit = TRUE)
  observeEvent(input$point_alpha,         { vp$point_alpha     <- input$point_alpha },          ignoreInit = TRUE)
  observeEvent(input$expr_gene_selector,  { if (nchar(input$expr_gene_selector %||% "") > 0) vp$expr_gene <- input$expr_gene_selector }, ignoreInit = TRUE)
  observeEvent(input$expr_plot_type,      { vp$expr_plot_type  <- input$expr_plot_type },       ignoreInit = TRUE)
  observeEvent(input$marker_cluster_filter, { vp$marker_cluster <- input$marker_cluster_filter }, ignoreInit = TRUE)

  observeEvent(input$cluster_filter, {
    d <- app_data(); req(d$meta)
    all_cl <- levels(d$meta$seurat_clusters)
    vp$show_clusters <- if (setequal(input$cluster_filter, all_cl)) NULL else input$cluster_filter
  }, ignoreInit = TRUE)

  # Show/hide gene selector based on color_by
  observe({
    shinyjs::toggleElement("gene_selector_div", condition = vp$color_by == "gene_expression")
  })

  # --- Plot outputs ---

  output$umap_plot <- renderPlotly({
    req(data_loaded())
    build_umap_plot(app_data(), reactiveValuesToList(vp))
  })

  output$expr_plot <- renderPlotly({
    req(data_loaded())
    p <- build_expression_plot(app_data(), reactiveValuesToList(vp))
    if (is.null(p)) {
      plot_ly() %>%
        layout(title = list(text = "Select a gene in the sidebar to view expression",
                            font = list(color = "#999")),
               xaxis = list(visible = FALSE), yaxis = list(visible = FALSE),
               paper_bgcolor = "rgba(0,0,0,0)")
    } else p
  })

  output$qc_plot <- renderPlotly({
    req(data_loaded())
    build_qc_plot(app_data())
  })

  output$var_feat_plot <- renderPlotly({
    req(data_loaded())
    p <- build_var_feat_plot(app_data())
    if (is.null(p)) plot_ly() else p
  })

  output$markers_table <- renderDT({
    req(data_loaded())
    markers <- app_data()$markers
    if (is.null(markers)) return(datatable(data.frame(message = "No markers data found.")))

    cl <- vp$marker_cluster %||% "all"
    df <- if (cl == "all") markers else markers[markers$cluster == cl, ]

    df <- df %>%
      dplyr::mutate(
        p_val_adj  = formatC(p_val_adj,  format = "e", digits = 2),
        avg_log2FC = round(avg_log2FC, 3),
        pct.1      = round(pct.1, 3),
        pct.2      = round(pct.2, 3)
      ) %>%
      dplyr::arrange(cluster, dplyr::desc(as.numeric(avg_log2FC)))

    datatable(df,
              options  = list(pageLength = 25, scrollX = TRUE,
                              order = list(list(which(names(df) == "avg_log2FC") - 1, "desc"))),
              rownames = FALSE,
              filter   = "top")
  })

  output$data_status <- renderText({
    if (!data_loaded()) {
      "No data — attach seurat-pbmc3k-processed-objects"
    } else {
      d <- app_data()
      paste0(nrow(d$meta), " cells · ", nlevels(d$meta$seurat_clusters), " clusters · ",
             if (!is.null(d$expr)) paste0(nrow(d$expr), " HVGs") else "no expr matrix")
    }
  })

  # --- Chat ---

  observeEvent(input$chat_submit, {
    msg <- trimws(input$chat_input %||% "")
    if (nchar(msg) == 0) return()

    # Append user message
    history <- chat_history()
    history <- c(history, list(list(role = "user", content = msg)))
    chat_history(history)

    # Clear textarea and disable submit while waiting
    shinyjs::runjs('document.getElementById("chat_input").value = "";')
    shinyjs::disable("chat_submit")
    shinyjs::html("chat_submit_label", "Thinking…")

    # Call Claude
    result <- call_claude_api(history, reactiveValuesToList(vp))

    # Apply any param changes
    param_fields <- c("color_by", "selected_gene", "color_scheme", "point_size",
                      "point_alpha", "show_clusters", "main_reduction",
                      "expr_gene", "expr_plot_type", "marker_cluster")
    for (f in param_fields) {
      val <- result[[f]]
      if (!is.null(val)) vp[[f]] <- val
    }

    # Append assistant reply
    reply   <- result$message %||% "Done."
    history <- c(history, list(list(role = "assistant", content = reply)))
    chat_history(history)

    # Re-enable
    shinyjs::enable("chat_submit")
    shinyjs::html("chat_submit_label", "Send")

    # Scroll to bottom
    shinyjs::runjs('(function(){ var el = document.getElementById("chat_messages"); if(el) el.scrollTop = el.scrollHeight; })();')
  })

  output$chat_messages_ui <- renderUI({
    history <- chat_history()
    if (length(history) == 0) {
      return(div(
        class = "chat-hint",
        p("Ask me to change the visualization!"),
        tags$em('"Color by CD3D expression"'),
        tags$em('"Show only clusters 0 and 2"'),
        tags$em('"Switch to plasma color scheme"'),
        tags$em('"Show markers for cluster 3"'),
        tags$em('"Make points smaller"')
      ))
    }
    do.call(tagList, lapply(history, function(m) {
      div(
        class = paste("chat-msg", if (m$role == "user") "user-msg" else "assistant-msg"),
        div(class = "chat-bubble", m$content)
      )
    }))
  })
}
