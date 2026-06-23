eval_plot_code <- function(code, df) {
  tryCatch({
    local({
      df <- df
      eval(parse(text = code))
    })
  }, error = function(e) {
    plot_ly() %>%
      layout(
        title = list(text = paste0("Plot error: ", e$message), font = list(color = "#c0392b", size = 13)),
        xaxis = list(visible = FALSE), yaxis = list(visible = FALSE),
        paper_bgcolor = "rgba(0,0,0,0)"
      )
  })
}

empty_plot <- function(msg = "Select variables in the sidebar to render a plot.") {
  plot_ly() %>%
    layout(
      title      = list(text = msg, font = list(color = "#999", size = 14)),
      xaxis      = list(visible = FALSE),
      yaxis      = list(visible = FALSE),
      paper_bgcolor = "rgba(0,0,0,0)"
    )
}

build_main_plot <- function(df, vp) {
  x           <- vp$x_var
  y           <- vp$y_var
  color       <- vp$color_var
  type        <- vp$plot_type    %||% "scatter"
  size        <- vp$point_size   %||% 6
  alpha       <- vp$point_alpha  %||% 0.8
  pt_color    <- vp$point_color  # single solid color; NULL = default plotly blue
  bar_mode    <- vp$bar_mode     %||% "group"
  log_x       <- isTRUE(vp$log_x)
  log_y       <- isTRUE(vp$log_y)
  title       <- vp$title  %||% ""
  x_label     <- vp$x_label %||% x %||% ""
  y_label     <- vp$y_label %||% y %||% ""

  # Map color_scheme name → plotly colorscale string (case-insensitive passthrough for known ones)
  cs_map <- c(viridis="Viridis", plasma="Plasma", magma="Magma", inferno="Inferno",
              cividis="Cividis", blues="Blues", reds="Reds", greens="Greens",
              rdbu="RdBu", spectral="Spectral", ylorrd="YlOrRd", ylgnbu="YlGnBu",
              rdylgn="RdYlGn", picnic="Picnic", portland="Portland", jet="Jet")
  cs_key <- tolower(vp$color_scheme %||% "viridis")
  cs     <- cs_map[[cs_key]] %||% "Viridis"

  if (is.null(df) || nrow(df) == 0) return(empty_plot())

  # Histogram needs only x
  if (type == "histogram") {
    if (is.null(x) || !x %in% names(df)) return(empty_plot("Select an X variable."))
    p <- plot_ly(df, x = ~get(x), type = "histogram",
                 marker = if (!is.null(pt_color)) list(color = pt_color) else list())
    return(p %>% layout(
      title  = list(text = title),
      xaxis  = list(title = x_label, type = if (log_x) "log" else "-"),
      yaxis  = list(title = "Count",  type = if (log_y) "log" else "-")
    ))
  }

  if (is.null(x) || !x %in% names(df)) return(empty_plot("Select an X variable."))
  if (is.null(y) || !y %in% names(df)) return(empty_plot("Select a Y variable."))

  hover <- paste0(x, ": ", df[[x]], "<br>", y, ": ", df[[y]])
  if (!is.null(color) && color %in% names(df))
    hover <- paste0(hover, "<br>", color, ": ", df[[color]])

  if (type == "scatter") {
    if (!is.null(color) && color %in% names(df) && is.numeric(df[[color]])) {
      p <- plot_ly(df, x = ~get(x), y = ~get(y),
                   type = "scatter", mode = "markers",
                   marker = list(color = ~get(color), size = size, opacity = alpha,
                                 colorscale = cs, showscale = TRUE,
                                 colorbar = list(title = color)),
                   text = hover, hoverinfo = "text")
    } else if (!is.null(color) && color %in% names(df)) {
      p <- plot_ly(df, x = ~get(x), y = ~get(y),
                   color = ~as.character(get(color)),
                   type = "scatter", mode = "markers",
                   marker = list(size = size, opacity = alpha),
                   text = hover, hoverinfo = "text")
    } else {
      marker_spec <- list(size = size, opacity = alpha)
      if (!is.null(pt_color)) marker_spec$color <- pt_color
      p <- plot_ly(df, x = ~get(x), y = ~get(y),
                   type = "scatter", mode = "markers",
                   marker = marker_spec,
                   text = hover, hoverinfo = "text")
    }

  } else if (type == "line") {
    line_spec   <- list(width = 2)
    marker_spec <- list(size = max(3, size - 2), opacity = alpha)
    if (!is.null(pt_color)) { line_spec$color <- pt_color; marker_spec$color <- pt_color }
    p <- plot_ly(df, x = ~get(x), y = ~get(y),
                 type = "scatter", mode = "lines+markers",
                 line = line_spec, marker = marker_spec,
                 text = hover, hoverinfo = "text")

  } else if (type == "bar") {
    if (!is.null(color) && color %in% names(df)) {
      p <- plot_ly(df, x = ~get(x), y = ~get(y),
                   color = ~as.character(get(color)), type = "bar")
    } else {
      marker_spec <- list()
      if (!is.null(pt_color)) marker_spec$color <- pt_color
      p <- plot_ly(df, x = ~get(x), y = ~get(y), type = "bar", marker = marker_spec)
    }
  } else {
    return(empty_plot())
  }

  p %>% layout(
    title    = list(text = title),
    xaxis    = list(title = x_label, type = if (log_x) "log" else "-"),
    yaxis    = list(title = y_label, type = if (log_y) "log" else "-"),
    barmode  = bar_mode
  )
}

build_dist_plot <- function(df, vp) {
  var  <- vp$dist_var
  type <- vp$dist_type %||% "histogram"

  if (is.null(df) || nrow(df) == 0) return(empty_plot())
  if (is.null(var) || !var %in% names(df))
    return(empty_plot("Select a variable in the sidebar."))

  if (type == "histogram") {
    plot_ly(df, x = ~get(var), type = "histogram") %>%
      layout(xaxis = list(title = var), yaxis = list(title = "Count"))

  } else if (type == "density") {
    plot_ly(df, x = ~get(var), type = "histogram", histnorm = "probability density") %>%
      layout(xaxis = list(title = var), yaxis = list(title = "Density"))

  } else if (type == "box") {
    plot_ly(df, y = ~get(var), type = "box", name = var) %>%
      layout(yaxis = list(title = var))

  } else if (type == "violin") {
    plot_ly(df, y = ~get(var), type = "violin", name = var,
            box = list(visible = TRUE), meanline = list(visible = TRUE)) %>%
      layout(yaxis = list(title = var))
  }
}
