suppressPackageStartupMessages({
  library(shiny)
  library(dplyr)
  library(DT)
  library(plotly)
})

source("/code/helpers/data_utils.R")
source("/code/helpers/plot_utils.R")

server <- function(input, output, session) {

  # Loaded data frame
  loaded_df <- reactiveVal(NULL)

  # Central visualization state — updated by sidebar controls
  vp <- reactiveValues(
    x_var        = NULL,
    y_var        = NULL,
    color_var    = NULL,
    plot_type    = "scatter",
    color_scheme = "viridis",
    point_color  = NULL,
    point_size   = 6,
    point_alpha  = 0.8,
    title        = NULL,
    x_label      = NULL,
    y_label      = NULL,
    log_x        = FALSE,
    log_y        = FALSE,
    bar_mode     = "group",
    dist_var     = NULL,
    dist_type    = "histogram"
  )

  # --- Populate file picker on startup ---

  observe({
    files <- find_data_files()
    if (length(files) == 0) {
      updateSelectInput(session, "file_picker",
                        choices  = c("No data files found in /data/" = ""),
                        selected = "")
    } else {
      updateSelectInput(session, "file_picker", choices = files, selected = files[[1]])
    }
  })

  # --- Load selected file ---

  observeEvent(input$file_picker, {
    req(nchar(input$file_picker) > 0)
    df <- tryCatch(load_file(input$file_picker), error = function(e) {
      showNotification(paste("Error loading file:", e$message), type = "error", duration = 8)
      NULL
    })
    loaded_df(df)

    if (!is.null(df)) {
      all_cols  <- names(df)
      none_opt  <- c("— none —" = "")

      updateSelectInput(session, "x_var",     choices = c(none_opt, all_cols))
      updateSelectInput(session, "y_var",     choices = c(none_opt, all_cols))
      updateSelectInput(session, "color_var", choices = c(none_opt, all_cols))
      updateSelectInput(session, "dist_var",  choices = c(none_opt, all_cols))

      # Reset vp column selections when a new file is loaded
      vp$x_var     <- NULL
      vp$y_var     <- NULL
      vp$color_var <- NULL
      vp$dist_var  <- NULL
    }
  }, ignoreInit = TRUE)

  # --- Sidebar → vp ---

  observeEvent(input$plot_type,    { vp$plot_type    <- input$plot_type },    ignoreInit = TRUE)
  observeEvent(input$color_scheme, { vp$color_scheme <- input$color_scheme }, ignoreInit = TRUE)
  observeEvent(input$point_size,   { vp$point_size   <- input$point_size },   ignoreInit = TRUE)
  observeEvent(input$point_alpha,  { vp$point_alpha  <- input$point_alpha },  ignoreInit = TRUE)
  observeEvent(input$dist_type,    { vp$dist_type    <- input$dist_type },    ignoreInit = TRUE)

  observeEvent(input$x_var,     { vp$x_var     <- if (nchar(input$x_var     %||% "") > 0) input$x_var     else NULL }, ignoreInit = TRUE)
  observeEvent(input$y_var,     { vp$y_var     <- if (nchar(input$y_var     %||% "") > 0) input$y_var     else NULL }, ignoreInit = TRUE)
  observeEvent(input$color_var, { vp$color_var <- if (nchar(input$color_var %||% "") > 0) input$color_var else NULL }, ignoreInit = TRUE)
  observeEvent(input$dist_var,  { vp$dist_var  <- if (nchar(input$dist_var  %||% "") > 0) input$dist_var  else NULL }, ignoreInit = TRUE)

  # --- Plot outputs ---

  output$main_plot <- renderPlotly({
    df <- loaded_df()
    if (is.null(df)) return(empty_plot("Attach a data asset and select a file to begin."))
    build_main_plot(df, reactiveValuesToList(vp))
  })

  output$dist_plot <- renderPlotly({
    df <- loaded_df()
    if (is.null(df)) return(empty_plot("Attach a data asset and select a file to begin."))
    build_dist_plot(df, reactiveValuesToList(vp))
  })

  output$data_table <- renderDT({
    df <- loaded_df()
    if (is.null(df)) return(datatable(data.frame(message = "No data loaded.")))
    datatable(df,
              options  = list(pageLength = 25, scrollX = TRUE),
              rownames = FALSE,
              filter   = "top")
  })

  output$data_summary <- renderPrint({
    df <- loaded_df()
    if (is.null(df)) cat("No data loaded.\n") else summary(df)
  })

  output$data_status <- renderText({
    df <- loaded_df()
    if (is.null(df)) "No data loaded"
    else paste0(nrow(df), " rows × ", ncol(df), " cols — ", basename(input$file_picker %||% ""))
  })

}
