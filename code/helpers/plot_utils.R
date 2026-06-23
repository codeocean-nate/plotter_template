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
  x     <- vp$x_var
  y     <- vp$y_var
  color <- vp$color_var
  type  <- vp$plot_type   %||% "scatter"
  size  <- vp$point_size  %||% 6
  alpha <- vp$point_alpha %||% 0.8
  cs    <- switch(vp$color_scheme %||% "viridis",
                  viridis = "Viridis", plasma = "Plasma", magma = "Magma",
                  Blues = "Blues", RdBu = "RdBu", "Viridis")

  if (is.null(df) || nrow(df) == 0) return(empty_plot())

  # Histogram only needs x
  if (type == "histogram") {
    if (is.null(x) || !x %in% names(df)) return(empty_plot("Select an X variable."))
    return(
      plot_ly(df, x = ~get(x), type = "histogram") %>%
        layout(xaxis = list(title = x), yaxis = list(title = "Count"))
    )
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
      p <- plot_ly(df, x = ~get(x), y = ~get(y),
                   type = "scatter", mode = "markers",
                   marker = list(size = size, opacity = alpha),
                   text = hover, hoverinfo = "text")
    }

  } else if (type == "line") {
    p <- plot_ly(df, x = ~get(x), y = ~get(y),
                 type = "scatter", mode = "lines+markers",
                 line = list(width = 2),
                 marker = list(size = max(3, size - 2), opacity = alpha),
                 text = hover, hoverinfo = "text")

  } else if (type == "bar") {
    if (!is.null(color) && color %in% names(df)) {
      p <- plot_ly(df, x = ~get(x), y = ~get(y),
                   color = ~as.character(get(color)), type = "bar")
    } else {
      p <- plot_ly(df, x = ~get(x), y = ~get(y), type = "bar")
    }
  } else {
    return(empty_plot())
  }

  p %>% layout(xaxis = list(title = x), yaxis = list(title = y))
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
