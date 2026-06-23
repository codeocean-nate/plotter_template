suppressPackageStartupMessages({
  library(shiny)
  library(shinyjs)
  library(dplyr)
  library(DT)
  library(plotly)
  library(jsonlite)
  library(httr)
})

source("/code/helpers/data_utils.R")
source("/code/helpers/plot_utils.R")
source("/code/helpers/claude_chat.R")

server <- function(input, output, session) {

  # Loaded data frame
  loaded_df <- reactiveVal(NULL)

  # Central visualization state — updated by sidebar controls or Claude chat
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

  # Chat history: list of {role, content}
  chat_history <- reactiveVal(list())

  # Last Claude-generated plot code
  generated_plot_code <- reactiveVal(NULL)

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

  output$generated_plot <- renderPlotly({
    code <- generated_plot_code()
    if (is.null(code)) {
      return(empty_plot("Ask the assistant to generate a plot — e.g. \"make a heatmap\" or \"show a 3D scatter\"."))
    }
    eval_plot_code(code, loaded_df())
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

  # --- Chat ---

  observeEvent(input$chat_submit, {
    msg <- trimws(input$chat_input %||% "")
    if (nchar(msg) == 0) return()

    history <- chat_history()
    history <- c(history, list(list(role = "user", content = msg)))
    chat_history(history)

    shinyjs::runjs('document.getElementById("chat_input").value = "";')
    shinyjs::disable("chat_submit")
    shinyjs::html("chat_submit", '<span class="fa fa-spinner fa-spin"></span> Thinking…')

    result <- call_claude_api(history, reactiveValuesToList(vp), loaded_df())

    all_vp_fields <- c("x_var","y_var","color_var","plot_type","color_scheme",
                       "point_color","point_size","point_alpha",
                       "title","x_label","y_label","log_x","log_y","bar_mode",
                       "dist_var","dist_type")
    for (f in all_vp_fields) {
      val <- result[[f]]
      if (!is.null(val)) vp[[f]] <- if (is.character(val) && nchar(val) == 0) NULL else val
    }

    # If Claude generated plot code, store it and switch to that tab
    if (!is.null(result$code) && nchar(trimws(result$code)) > 0) {
      generated_plot_code(result$code)
      updateTabsetPanel(session, "main_tabs", selected = "Generated Plot")
    }

    reply   <- result$message %||% "Done."
    history <- c(history, list(list(role = "assistant", content = reply)))
    chat_history(history)

    shinyjs::enable("chat_submit")
    shinyjs::html("chat_submit", '<span class="fa fa-paper-plane"></span> Send')
    shinyjs::runjs('(function(){ var el = document.getElementById("chat_messages"); if(el) el.scrollTop = el.scrollHeight; })();')
  })

  output$chat_messages_ui <- renderUI({
    history <- chat_history()
    if (length(history) == 0) {
      return(div(
        class = "chat-hint",
        p("Ask me to change the visualization!"),
        tags$em('"Scatter of X vs Y colored by Z"'),
        tags$em('"Switch to a bar chart"'),
        tags$em('"Show the distribution of column A"'),
        tags$em('"Use plasma color scheme"'),
        tags$em('"Make the points smaller and more transparent"')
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
