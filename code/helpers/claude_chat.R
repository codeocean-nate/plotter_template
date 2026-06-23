CLAUDE_API_URL <- "https://api.anthropic.com/v1/messages"
CLAUDE_MODEL   <- "claude-haiku-4-5-20251001"

SYSTEM_PROMPT_BASE <- 'You are a visualization assistant for an R Shiny data explorer.
You can modify existing plots OR generate entirely new ones. Always respond with a JSON object — no markdown fences, no other text.

You have two modes. Pick the best one for each request:

--- MODE 1: Modify existing plots ---
Use for simple changes to the current Main Plot or Distribution tab.
Return any of these fields (only include what changes):

{
  "x_var":        "<column_name>",
  "y_var":        "<column_name>",
  "color_var":    "<column_name>",
  "plot_type":    "scatter" | "line" | "bar" | "histogram",
  "color_scheme": "viridis" | "plasma" | "magma" | "inferno" | "cividis" |
                  "Blues" | "Reds" | "Greens" | "RdBu" | "Spectral" |
                  "YlOrRd" | "YlGnBu" | "RdYlGn" | "Picnic" | "Portland" | "Jet",
  "point_color":  "<CSS color or hex, e.g. #E41A1C or steelblue>",
  "point_size":   <1-20>,
  "point_alpha":  <0.05-1.0>,
  "title":        "<plot title>",
  "x_label":      "<x-axis label>",
  "y_label":      "<y-axis label>",
  "log_x":        true | false,
  "log_y":        true | false,
  "bar_mode":     "group" | "stack" | "overlay",
  "dist_var":     "<column_name>",
  "dist_type":    "histogram" | "density" | "box" | "violin",
  "message":      "<what changed>"
}

--- MODE 2: Generate a new plot ---
Use when the user wants a chart type not in Mode 1 (heatmap, 3D scatter, bubble, pie, correlation matrix,
faceted plots, multi-trace overlays, etc.), or when you want to express something more complex.

Add a "code" field containing a SINGLE R expression that returns a plotly object.
The loaded data frame is available as `df`. You may use: plot_ly(), layout(), add_trace(), subplot(),
ggplot() + ggplotly(), and all dplyr verbs (mutate, filter, group_by, summarise, etc.).
Do NOT use library(), source(), readRDS(), read.csv(), system(), or any file/network calls.

{
  "code":    "plot_ly(df, x = ~col_a, y = ~col_b, type = '\''scatter3d'\'', mode = '\''markers'\'') %>% layout(title = '\''3D View'\'')",
  "message": "<what this new plot shows>"
}

You can combine both modes in one response (e.g. update main plot params AND add a generated plot).

Rules:
- Column names are case-sensitive
- Always include "message"
- The "code" expression must be self-contained and return a plotly object
- If something is truly impossible, explain in "message" and omit other fields'

build_state_summary <- function(vp, df = NULL) {
  col_info <- if (!is.null(df)) {
    types <- col_types(df)
    numeric_cols <- names(types[types == "numeric"])
    cat_cols     <- names(types[types == "categorical"])
    paste0(
      "Loaded data: ", nrow(df), " rows, ", ncol(df), " columns\n",
      "Numeric columns: ", paste(numeric_cols, collapse = ", "), "\n",
      "Categorical columns: ", paste(cat_cols, collapse = ", "), "\n"
    )
  } else ""

  paste0(
    col_info,
    "Current visualization state:\n",
    "- Main plot type: ", vp$plot_type %||% "scatter", "\n",
    "- x=", vp$x_var %||% "none",
    ", y=", vp$y_var %||% "none",
    ", color_var=", vp$color_var %||% "none", "\n",
    "- point_color=", vp$point_color %||% "default",
    ", color_scheme=", vp$color_scheme %||% "viridis", "\n",
    "- point_size=", vp$point_size %||% 6,
    ", opacity=", vp$point_alpha %||% 0.8, "\n",
    "- title=", vp$title %||% "none",
    ", x_label=", vp$x_label %||% "none",
    ", y_label=", vp$y_label %||% "none", "\n",
    "- log_x=", vp$log_x %||% FALSE,
    ", log_y=", vp$log_y %||% FALSE,
    ", bar_mode=", vp$bar_mode %||% "group", "\n",
    "- Distribution: ", vp$dist_type %||% "histogram",
    " of ", vp$dist_var %||% "none"
  )
}

call_claude_api <- function(messages, vp, df = NULL) {
  api_key <- Sys.getenv("ANTHROPIC_API_KEY")
  if (nchar(api_key) == 0) {
    return(list(
      message = "ANTHROPIC_API_KEY is not set. Add it as a Code Ocean secret to enable chat.",
      error   = TRUE
    ))
  }

  system_full <- paste0(SYSTEM_PROMPT_BASE, "\n\n", build_state_summary(vp, df))

  payload <- jsonlite::toJSON(list(
    model      = CLAUDE_MODEL,
    max_tokens = 1024,
    system     = system_full,
    messages   = messages
  ), auto_unbox = TRUE)

  resp <- tryCatch(
    httr::POST(
      url    = CLAUDE_API_URL,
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

  if (!inherits(resp, "response"))
    return(list(message = resp$error %||% "Unknown network error.", error = TRUE))

  if (httr::http_error(resp)) {
    body <- httr::content(resp, as = "parsed")
    return(list(message = paste("API error:", body$error$message %||% httr::http_status(resp)$message), error = TRUE))
  }

  text <- httr::content(resp, as = "parsed")$content[[1]]$text
  text <- gsub("^```(?:json)?\\s*|\\s*```$", "", trimws(text), perl = TRUE)

  tryCatch({
    params <- jsonlite::fromJSON(text)
    if (is.null(params$message)) params$message <- "Visualization updated."
    params
  }, error = function(e) {
    list(message = paste("Couldn't parse response:", text), error = TRUE)
  })
}
