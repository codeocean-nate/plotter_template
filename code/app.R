suppressPackageStartupMessages({
  library(shiny)
  library(shinydashboard)
  library(shinyjs)
})

source("ui.R")
source("server.R")

shinyApp(ui = ui, server = server)
