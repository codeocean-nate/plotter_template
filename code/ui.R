suppressPackageStartupMessages({
  library(shinydashboard)
  library(shinyjs)
  library(DT)
  library(plotly)
})

chat_css <- "
/* Chat panel */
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
.user-msg  { justify-content: flex-end; }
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
.chat-input-area textarea {
  resize: none;
  font-size: 13px;
  border-radius: 6px;
}
.chat-input-area .btn {
  width: 100%;
  margin-top: 6px;
  background: #3c8dbc;
  color: #fff;
  border: none;
}
.chat-hint {
  text-align: center;
  color: #999;
  font-size: 12px;
  padding: 16px 8px;
}
.chat-hint em { display: block; margin: 4px 0; color: #666; }
/* hide shiny default message for empty plotly */
.js-plotly-plot .plotly.html-widget { min-height: 100px; }
"

ui <- dashboardPage(
  skin = "blue",

  dashboardHeader(
    title = "PBMC3k Explorer",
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

      h4("Visualization", style = "margin-top: 0; color: #fff;"),

      selectInput("main_reduction", "Reduction",
                  choices  = c("UMAP" = "umap", "PCA" = "pca"),
                  selected = "umap"),

      selectInput("color_by", "Color cells by",
                  choices = c(
                    "Cluster"            = "seurat_clusters",
                    "UMI count"          = "nCount_RNA",
                    "Gene count"         = "nFeature_RNA",
                    "Mitochondrial %"    = "percent.mt",
                    "Gene expression"    = "gene_expression",
                    "PC 1" = "PC_1", "PC 2" = "PC_2", "PC 3" = "PC_3",
                    "PC 4" = "PC_4", "PC 5" = "PC_5"
                  ),
                  selected = "seurat_clusters"),

      tags$div(
        id = "gene_selector_div",
        selectizeInput("gene_selector", "Gene",
                       choices = NULL, selected = NULL,
                       options = list(placeholder = "Search HVGs…", maxItems = 1))
      ),

      selectInput("color_scheme", "Color scale (continuous)",
                  choices  = c("Viridis" = "viridis", "Plasma" = "plasma",
                               "Magma" = "magma", "Blues" = "Blues", "RdBu" = "RdBu"),
                  selected = "viridis"),

      sliderInput("point_size",  "Point size",  min = 1,   max = 10,  value = 3,   step = 0.5),
      sliderInput("point_alpha", "Opacity",     min = 0.1, max = 1.0, value = 0.7, step = 0.05),

      hr(style = "border-color: #4a9abf;"),

      h4("Clusters", style = "color: #fff;"),
      checkboxGroupInput("cluster_filter", NULL,
                         choices  = as.character(0:8),
                         selected = as.character(0:8),
                         inline   = TRUE),

      hr(style = "border-color: #4a9abf;"),

      h4("Expression Tab", style = "color: #fff;"),
      selectizeInput("expr_gene_selector", "Gene",
                     choices = NULL, selected = NULL,
                     options = list(placeholder = "Search HVGs…", maxItems = 1)),
      selectInput("expr_plot_type", "Plot type",
                  choices  = c("Violin" = "violin", "Box" = "box", "Dot" = "dot"),
                  selected = "violin"),

      hr(style = "border-color: #4a9abf;"),

      h4("Markers Tab", style = "color: #fff;"),
      selectInput("marker_cluster_filter", "Cluster",
                  choices  = c("All" = "all", as.character(0:8)),
                  selected = "all")
    )
  ),

  dashboardBody(
    fluidRow(
      # Main plot area
      column(
        width = 9,
        tabsetPanel(
          id = "main_tabs",

          tabPanel("UMAP / PCA",
            icon = icon("circle-dot"),
            div(style = "padding-top: 10px;",
              plotlyOutput("umap_plot", height = "620px")
            )
          ),

          tabPanel("Gene Expression",
            icon = icon("chart-line"),
            div(style = "padding-top: 10px;",
              plotlyOutput("expr_plot", height = "550px")
            )
          ),

          tabPanel("Cluster Markers",
            icon = icon("dna"),
            div(style = "padding-top: 10px;",
              DTOutput("markers_table")
            )
          ),

          tabPanel("QC Metrics",
            icon = icon("heart-pulse"),
            div(style = "padding-top: 10px;",
              plotlyOutput("qc_plot", height = "700px")
            )
          ),

          tabPanel("Variable Features",
            icon = icon("chart-scatter"),
            div(style = "padding-top: 10px;",
              plotlyOutput("var_feat_plot", height = "550px")
            )
          )
        )
      ),

      # Chat panel
      column(
        width = 3,
        div(
          class = "chat-panel",
          div(class = "chat-header",
              icon("robot"), " Visualization Assistant"),
          div(id = "chat_messages", class = "chat-messages",
              uiOutput("chat_messages_ui")),
          div(class = "chat-input-area",
              tags$textarea(
                id    = "chat_input",
                class = "form-control",
                rows  = "3",
                placeholder = 'e.g. "Color by CD3D expression"'
              ),
              tags$script(HTML('
                $(document).on("keydown", "#chat_input", function(e) {
                  if (e.key === "Enter" && !e.shiftKey) {
                    e.preventDefault();
                    $("#chat_submit").click();
                  }
                });
              ')),
              actionButton("chat_submit", label = tagList(icon("paper-plane"), " Send"),
                           class = "btn btn-primary btn-block")
          )
        )
      )
    )
  )
)
