CLAUDE_API_URL <- "https://api.anthropic.com/v1/messages"
CLAUDE_MODEL   <- "claude-haiku-4-5-20251001"

SYSTEM_PROMPT_BASE <- 'You are a visualization assistant for an R Shiny data explorer.
Your ONLY job is to modify how data is visualized — you cannot load different data or run analysis.

Respond ONLY with a JSON object. No other text, no markdown fences.
Available parameters (include only fields you want to change):

{
  "x_var":        "<column_name>",
  "y_var":        "<column_name>",
  "color_var":    "<column_name>",
  "plot_type":    "scatter" | "line" | "bar" | "histogram",
  "color_scheme": "viridis" | "plasma" | "magma" | "Blues" | "RdBu",
  "point_size":   <1-15>,
  "point_alpha":  <0.1-1.0>,
  "dist_var":     "<column_name>",
  "dist_type":    "histogram" | "density" | "box" | "violin",
  "message":      "<2-sentence description of what changed>"
}

Rules:
- Column names must match exactly (case-sensitive)
- Only include fields you are changing; always include "message"
- If the request is outside visualization scope, set only "message" explaining why'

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
    ", color=", vp$color_var %||% "none", "\n",
    "- Point size: ", vp$point_size %||% 6,
    ", opacity: ", vp$point_alpha %||% 0.8, "\n",
    "- Color scheme: ", vp$color_scheme %||% "viridis", "\n",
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
    max_tokens = 512,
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
