suppressPackageStartupMessages({
  library(shinydashboard)
  library(shinyjs)
  library(DT)
  library(plotly)
})

chat_css <- "
.chat-panel {
  display: flex;
  flex-direction: column;
  height: calc(100vh - 180px);
  min-height: 400px;
  background: #fff;
  border: 1px solid #ddd;
  border-radius: 6px;
  overflow: hidden;
}
.chat-header {
  background: #3c8dbc;
  color: #fff;
  padding: 10px 14px;
  font-weight: 600;
  font-size: 14px;
  flex-shrink: 0;
}
.chat-messages {
  flex: 1;
  overflow-y: auto;
  padding: 12px;
  background: #f8f9fa;
}
.chat-msg { margin-bottom: 10px; display: flex; }
.user-msg      { justify-content: flex-end; }
.assistant-msg { justify-content: flex-start; }
.chat-bubble {
  max-width: 85%;
  padding: 8px 12px;
  border-radius: 16px;
  font-size: 13px;
  line-height: 1.45;
  word-break: break-word;
}
.user-msg .chat-bubble {
  background: #3c8dbc;
  color: #fff;
  border-bottom-right-radius: 4px;
}
.assistant-msg .chat-bubble {
  background: #fff;
  color: #333;
  border: 1px solid #e0e0e0;
  border-bottom-left-radius: 4px;
}
.chat-input-area {
  padding: 10px;
  background: #fff;
  border-top: 1px solid #e0e0e0;
  flex-shrink: 0;
}
.chat-input-area textarea { resize: none; font-size: 13px; border-radius: 6px; }
.chat-input-area .btn { width: 100%; margin-top: 6px; background: #3c8dbc; color: #fff; border: none; }
.chat-hint { text-align: center; color: #999; font-size: 12px; padding: 16px 8px; }
.chat-hint em { display: block; margin: 3px 0; color: #666; }
"

ui <- dashboardPage(
  skin = "blue",

  dashboardHeader(
    title = "Data Explorer",
    tags$li(
      class = "dropdown",
      style = "padding: 8px 16px; color: #fff; font-size: 13px;",
      textOutput("data_status", inline = TRUE)
    )
  ),

  dashboardSidebar(
    useShinyjs(),
    tags$style(HTML(chat_css)),

    tags$div(style = "padding: 14px;",

      h4("Data", style = "margin-top: 0; color: #fff;"),
      selectInput("file_picker", NULL, choices = NULL),

      hr(style = "border-color: #4a9abf;"),

      h4("Main Plot", style = "color: #fff;"),

      selectInput("plot_type", "Type",
                  choices  = c("Scatter" = "scatter", "Line" = "line",
                               "Bar" = "bar", "Histogram" = "histogram"),
                  selected = "scatter"),

      selectInput("x_var",     "X axis",  choices = NULL),
      selectInput("y_var",     "Y axis",  choices = NULL),
      selectInput("color_var", "Color by", choices = NULL),

      selectInput("color_scheme", "Color scale (continuous)",
                  choices  = c("Viridis" = "viridis", "Plasma" = "plasma",
                               "Magma" = "magma", "Blues" = "Blues", "RdBu" = "RdBu"),
                  selected = "viridis"),

      sliderInput("point_size",  "Point size", min = 1,   max = 15,  value = 6,   step = 0.5),
      sliderInput("point_alpha", "Opacity",    min = 0.1, max = 1.0, value = 0.8, step = 0.05),

      hr(style = "border-color: #4a9abf;"),

      h4("Distribution", style = "color: #fff;"),

      selectInput("dist_var",  "Variable", choices = NULL),
      selectInput("dist_type", "Type",
                  choices  = c("Histogram" = "histogram", "Density" = "density",
                               "Box" = "box", "Violin" = "violin"),
                  selected = "histogram")
    )
  ),

  dashboardBody(
    fluidRow(

      column(
        width = 9,
        tabsetPanel(
          id = "main_tabs",

          tabPanel("Main Plot",
            icon = icon("chart-scatter"),
            div(style = "padding-top: 10px;",
              plotlyOutput("main_plot", height = "600px")
            )
          ),

          tabPanel("Distribution",
            icon = icon("chart-bar"),
            div(style = "padding-top: 10px;",
              plotlyOutput("dist_plot", height = "550px")
            )
          ),

          tabPanel("Data",
            icon = icon("table"),
            div(style = "padding-top: 10px;",
              DTOutput("data_table")
            )
          ),

          tabPanel("Summary",
            icon = icon("circle-info"),
            div(style = "padding-top: 14px;",
              verbatimTextOutput("data_summary")
            )
          ),

          tabPanel("Generated Plot",
            icon = icon("wand-magic-sparkles"),
            div(style = "padding-top: 10px;",
              plotlyOutput("generated_plot", height = "600px")
            )
          )
        )
      ),

      column(
        width = 3,
        div(
          class = "chat-panel",
          div(class = "chat-header", icon("robot"), " Visualization Assistant"),
          div(id = "chat_messages", class = "chat-messages",
              uiOutput("chat_messages_ui")),
          div(class = "chat-input-area",
              tags$textarea(
                id          = "chat_input",
                class       = "form-control",
                rows        = "3",
                placeholder = 'e.g. "Scatter of column A vs B, colored by C"'
              ),
              tags$script(HTML('
                $(document).on("keydown", "#chat_input", function(e) {
                  if (e.key === "Enter" && !e.shiftKey) {
                    e.preventDefault();
                    $("#chat_submit").click();
                  }
                });
              ')),
              actionButton("chat_submit",
                           label = tagList(icon("paper-plane"), " Send"),
                           class = "btn btn-primary btn-block")
          )
        )
      )
    )
  )
)
