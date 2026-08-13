suppressPackageStartupMessages({
  library(shinydashboard)
  library(DT)
  library(plotly)
})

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
        width = 12,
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
          )
        )
      )
    )
  )
)
