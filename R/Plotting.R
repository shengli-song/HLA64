
#' Apply Logicle Transformation to Numeric Vector
#'
#' Transforms raw fluorescence values using the logicle transformation and returns
#' a mapping of raw to transformed values.
#'
#' @param raw Numeric vector of raw values.
#' @param trans_col_name Character. Name of the transformed column in the returned data frame.
#'
#' @return A data.frame with columns `raw` and the transformed values named by `trans_col_name`.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' raw_vals <- c(0, 100, 1000, 10000, 50000)
#' mapping <- logicle_trans_map(raw_vals, "transformed")
#' }
logicle_trans_map <- function(raw,
                              trans_col_name)
{
  logicle <- flowCore::logicleTransform(t = 2^18, w = 0.5, m = 4.5, a = 0)
  transformed <- logicle(raw)

  trans_map <- stats::setNames(data.frame(raw, transformed), c("raw", trans_col_name))
  return(trans_map)
}



#' Generate Logicle-Transformed Tick Map with Labels
#'
#' Creates a mapping of raw values to logicle-transformed values for plotting axes,
#' and attaches formatted labels for major and minor ticks.
#'
#' @param label_raw Numeric vector of raw values to be labeled on the axis
#'                  (default: c(-100, 0, 100, 1e3, 1e4, 1e5)).
#'
#' @return A data.frame containing:
#'   \describe{
#'     \item{raw}{Raw numeric values.}
#'     \item{trans_ticks}{Logicle-transformed values.}
#'     \item{labels}{Formatted axis labels (e.g., "10^3") for major ticks; empty string for minor ticks.}
#'     \item{major_ticks}{Numeric values corresponding to major tick positions; empty string for minor ticks.}
#'   }
#'
#' @export

tick_trans_map <- function(label_raw = c(-100, 0, 100, 1e3, 1e4, 1e5))
{
  bases <- c(-100, -10, -1, 1, 10, 100, 1000, 1e4, 1e5)
  multipliers <- 1:9
  raw <- c(0, as.vector(outer(bases, multipliers, FUN = "*")))

  tick_map <- logicle_trans_map(raw = raw, trans_col_name = "trans_ticks")

  labels <- sapply(label_raw, function(x) {
    if (x == 0) {
      "0"
    } else {
      sign_str <- if (x < 0) "-" else ""
      power <- round(log10(abs(x)))
      paste0(sign_str, "10^", power)
    }
  })

  label_map <- data.frame(raw = label_raw, labels)

  major_tick_map <- data.frame(raw = c(-100, -10, -1, 0, 1, 10, 100, 1e3, 1e4, 1e5))
  major_tick_map$major_ticks <- major_tick_map$raw

  tick_map <- tick_map %>%
    dplyr::arrange(raw) %>%
    dplyr::left_join(label_map, by = "raw") %>%
    dplyr::mutate(labels = ifelse(is.na(labels), "", labels)) %>%
    dplyr::left_join(major_tick_map, by = "raw") %>%
    dplyr::mutate(major_ticks = ifelse(is.na(major_ticks), "", major_ticks))

  return(tick_map)
}



#' Convert character labels to expressions for power-of-10 axis ticks
#'
#' Converts a character vector like c("", "-10^2", "0", "10^3", ...)
#' into an expression vector suitable for `ggplot2` axis labels.
#'
#' @param label_vec Character vector of labels, possibly including "" for blanks
#'
#' @return An expression vector usable in ggplot2 `scale_x_continuous(labels = ...)` or `scale_y_continuous(labels = ...)`
#'
#' @examples
#' labels <- c("", "-10^2", "0", "10^2", "10^3")
#' make_power10_labels(labels)
#'
#' @export

make_power10_labels <- function(label_vec)
{
  # Convert a character vector like c("", "-10^2", "0", "10^3", ...)
  # into an expression vector usable by ggplot2
  expr_list <- lapply(label_vec, function(lbl) {
    if (lbl == "" || is.na(lbl)) {
      quote("")  # blank label
    } else {
      parse(text = lbl)[[1]]  # convert string like "10^2" to an expression
    }
  })
  as.expression(expr_list)
}




#' Generate Allele Barcode Mapping
#'
#' Creates a mapping of 6-bit binary barcodes to HLA alleles across four groups
#' (A, B, DQ, DR). Used for downstream demultiplexing of barcoded samples.
#'
#' @return A data.table with two columns:
#'   \describe{
#'     \item{barcode}{6-bit binary string representing the barcode.}
#'     \item{allele}{Corresponding HLA allele or negative control.}
#'   }
#'
#' @export

get_allele_map <- function() {
  allele_groups <- list(
    c("Negative_1", "A*01:01", "A*02:01", "A*03:01", "A*11:01", "A*23:01", "A*24:02", "A*26:01",
      "A*29:02", "A*30:01", "A*31:01", "A*32:01", "A*33:03", "A*34:02", "A*68:01", "A*74:01"),
    c("B*07:02", "B*08:01", "B*13:02", "B*15:01", "B*18:01", "B*35:01", "B*40:01", "B*44:03",
      "B*46:01", "B*49:01", "B*51:01", "B*52:01", "B*53:01", "B*55:01", "B*57:01", "B*58:01"),
    c("DQA1*01:01/DQB1*05:01", "DQA1*01:02/DQB1*05:02", "DQA1*01:02/DQB1*06:02", "DQA1*01:02/DQB1*06:04",
      "DQA1*01:02/DQB1*06:09", "DQA1*01:03/DQB1*06:03", "DQA1*02:01/DQB1*02:02", "DQA1*03:01/DQB1*03:02",
      "DQA1*03:01/DQB1*03:03", "DQA1*03:02/DQB1*03:02", "DQA1*03:03/DQB1*04:01", "DQA1*04:01/DQB1*04:02",
      "DQA1*05:01/DQB1*02:01", "DQA1*05:03/DQB1*03:01", "DQA1*05:05/DQB1*03:19", "DQA1*06:01/DQB1*03:01"),
    c("DRB1*01:01", "DRB1*03:01", "DRB1*04:01", "DRB1*07:01", "DRB1*09:01", "DRB1*10:01", "DRB1*11:01", "DRB1*12:02",
      "DRB1*13:01", "DRB1*14:01", "DRB1*15:01", "DRB1*16:02", "DRB3*02:02", "DRB4*01:03", "DRB5*01:01", "Negative_2")
  )

  alleles <- unlist(allele_groups)

  int_to_bin6 <- function(x) {
    sapply(x, function(i) paste0(rev(as.integer(intToBits(i))[1:6]), collapse = ""))
  }

  allele_map <- data.table::data.table(
    barcode = int_to_bin6(0:63),
    allele = alleles
  )

  return(allele_map)
}




#' Custom Piecewise Linear Transformation for Visualization
#'
#' Defines a two-segment linear transformation that compresses or expands
#' portions of an axis range, typically for better visualization of populations
#' spanning wide dynamic ranges (e.g., negative and positive fluorescence signals).
#'
#' @param cut1 Numeric. Breakpoint separating the lower and upper segments.
#'   Default is 1.3.
#' @param w1 Numeric. Proportion of the transformed scale assigned to the
#'   lower segment (between `min_val` and `cut1`). Default is 0.15.
#' @param min_val Numeric. Minimum value of the input domain. Default is -2.
#' @param max_val Numeric. Maximum value of the input domain. Default is 4.5.
#'
#' @return A transformation object created by \code{scales::trans_new()},
#'   suitable for use in \pkg{ggplot2} scale functions such as:
#'   \code{scale_x_continuous(trans = piecewise_transform())}.
#'
#' @details
#' The transformation maps the input domain \code{[min_val, max_val]} onto
#' \code{[0, 1]} in two linear segments:
#' \itemize{
#'   \item Segment 1: \code{min_val → cut1} mapped to \code{0 → w1}
#'   \item Segment 2: \code{cut1 → max_val} mapped to \code{w1 → 1}
#' }
#' This provides smooth compression around the breakpoint, preserving
#' proportionality within each region.
#'
#' @examples
#' \dontrun{
#' ggplot(df, aes(x = signal, y = density)) +
#'   geom_line() +
#'   scale_x_continuous(trans = piecewise_transform(cut1 = 1.3, w1 = 0.2))
#' }
#'
#' @export

piecewise_transform <- function(cut1 = 1.3,
                                w1 = 0.15,
                                min_val = -2,
                                max_val = 4.5)
{
  w2 <- 1 - w1

  fwd <- function(x) {
    out <- rep(NA_real_, length(x))
    # segment 1: min_val..cut1 -> 0..w1
    idx1 <- !is.na(x) & x <= cut1 & x >= min_val
    out[idx1] <- (x[idx1] - min_val) / (cut1 - min_val) * w1
    # segment 2: cut1..max_val -> w1..w1+w2
    idx2 <- !is.na(x) & x > cut1 & x <= max_val
    out[idx2] <- w1 + (x[idx2] - cut1) / (max_val - cut1) * w2
    out
  }

  inv <- function(y) {
    out <- rep(NA_real_, length(y))
    # segment 1: 0..w1 -> min_val..cut1
    idx1 <- !is.na(y) & y <= w1
    out[idx1] <- min_val + y[idx1] / w1 * (cut1 - min_val)
    # segment 2: w1..w1+w2 -> cut1..max_val
    idx2 <- !is.na(y) & y > w1
    out[idx2] <- cut1 + (y[idx2] - w1) / w2 * (max_val - cut1)
    out
  }

  suppressMessages(scales::trans_new("trans_axis", fwd, inv, domain = c(min_val, max_val)))
}




#' Ridge Plot Visualization for HLA Reporter Cell Data
#'
#' Generates a ridgeline plot for visualizing fluorescence intensity distributions
#' across selected HLA loci and alleles. The function performs automatic background
#' trimming using a two-component Gaussian mixture model, applies a piecewise
#' axis transformation, and supports optional barcode and allele label display.
#'
#' @param dt_plot A `data.table` or `data.frame` containing columns:
#'   \describe{
#'     \item{barcode}{Character vector of unique feature identifiers.}
#'     \item{transformed}{Numeric vector of transformed fluorescence values.}
#'     \item{binding}{Logical vector indicating binding activity (TRUE/FALSE).}
#'     \item{allele}{(Optional) HLA allele names corresponding to each barcode.}
#'   }
#' @param plot_title Character. Title of the plot.
#' @param x_title Character. Label for x-axis.
#' @param split_x Numeric. Position of the cut for the piecewise transformation.
#' @param left_portion Numeric. Fraction of left segment in piecewise transform (default 0.15).
#' @param show_barcode Logical. Whether to display barcodes (default FALSE).
#' @param show_allele Logical. Whether to display allele names (default FALSE).
#' @param plot_locus Character. Locus to plot, e.g., "ABQR" (default "ABQR").
#'
#' @details
#' The function automatically identifies the negative fluorescence population
#' using a two-component Gaussian mixture fit via \pkg{mixtools}, and determines
#' a data-driven lower cutoff (\eqn{\mu - 3\sigma}) for background trimming.
#' The cutoff is further constrained by 0.2%–2% quantiles to ensure robust behavior.
#'
#' Each allele’s distribution is normalized by its own maximum density, and plotted
#' using \pkg{ggridges}. The x-axis is nonlinearly compressed using a
#' piecewise transformation to highlight both negative and positive signal ranges.
#'
#' @return
#' A `ggplot2` object representing the ridgeline density plot.
#'
#' @export
ridge_plot <- function(dt_plot,
                       plot_title,
                       x_title,
                       split_x,
                       left_portion = 0.15,
                       show_barcode = FALSE,
                       show_allele = FALSE,
                       plot_locus = "ABQR")
{
  locus_to_prefix <- data.frame(locus = c("A", "B", "Q", "R"), prefix = c("00", "01", "10", "11"))

  selected_prefix <- locus_to_prefix %>%
    dplyr::filter(stringr::str_detect(plot_locus, locus)) %>%
    dplyr::pull(prefix)

  dt_plot <- dt_plot %>% dplyr::filter(substr(barcode, 1, 2) %in% selected_prefix)

  n_rows <- length(selected_prefix) * 16
  if (n_rows == 0) stop("No HLA locus selected for plotting.")

  sep_lines <- if (n_rows > 16) seq(16.5, n_rows, 16) else NULL
  y_max <- n_rows + 1.2

  allele_map <- get_allele_map()
  dt_plot <- data.table::merge.data.table(allele_map, dt_plot, by = "barcode") %>%
    dplyr::mutate(
      y_text = dplyr::case_when(
        show_allele & show_barcode ~ paste0("FP", barcode, "-", allele),
        show_barcode ~ paste0("FP", barcode),
        TRUE ~ allele
      )
    )

  # Add a dummy_row to force the x range extend to 4.5, raw = 2^18
  dummy_row <- dt_plot[1, ]
  dummy_row$transformed <- 4.5
  dt_plot <- base::rbind(dt_plot, dummy_row)


  # Uses a fast two-component Gaussian mixture to identify the negative peak
  vals <- dt_plot$transformed

  suppressMessages(
    suppressWarnings(
      utils::capture.output(
        mix <- mixtools::normalmixEM(vals, k = 2, maxit = 200, epsilon = 1e-3))))

  # Applies a statistically motivated cutoff (mean - 3σ for the negative mode)
  means <- sort(mix$mu)
  sds <- mix$sigma[order(mix$mu)]
  x_cutoff_auto <- means[1] - 3 * sds[1]

  # Adds percentile-based safety constraints to prevent extreme or pathological fits
  x_cutoff_high <- stats::quantile(dt_plot$transformed, probs = 0.02, na.rm = TRUE)
  x_cutoff_low <- stats::quantile(dt_plot$transformed, probs = 0.002, na.rm = TRUE)

  x_cutoff <- max(min(x_cutoff_auto, x_cutoff_high), x_cutoff_low)

  # Apply trimming
  dt_plot <- dt_plot[transformed >= x_cutoff]

  labels_raw <- c(0, 1e3, 1e4, 1e5)
  tick_map <- tick_trans_map(labels_raw)
  breaks <- tick_map$trans_ticks
  labels <- tick_map$labels[tick_map$major_ticks != ""]
  labels_expr <- make_power10_labels(labels)
  major_breaks <- breaks[tick_map$major_ticks != ""]
  minor_breaks <- breaks[tick_map$major_ticks == ""]
  show_y <- show_allele | show_barcode

  x_range <- base::range(dt_plot$transformed, na.rm = TRUE)

  # Safe density function
  safe_density <- function(x, x_range) {
    if (length(x) < 2) {
      # Return "empty" density so ridgeline still has a placeholder
      return(data.frame(transformed = seq(x_range[1], x_range[2], length.out = 512),
                        density = 0))
    }
    d <- stats::density(x, from = x_range[1], to = x_range[2], n = 512)
    data.frame(transformed = d$x, density = d$y / max(d$y, na.rm = TRUE))
  }

  # Build dt_norm
  dt_norm <- dt_plot %>%
    dplyr::group_by(allele) %>%
    dplyr::group_map(
      ~ {
        df <- safe_density(.x$transformed, x_range)
        df$allele <- .y$allele
        df
      },
      .keep = TRUE
    ) %>%
    dplyr::bind_rows() %>%
    dplyr::left_join(
      dt_plot %>%
        dplyr::select(allele, binding, y_text) %>%
        dplyr::distinct(),
      by = "allele"
    ) %>%
    dplyr::mutate(
      y_text = factor(y_text, levels = dt_plot$y_text[match(allele_map$allele, dt_plot$allele)])
    )

  min_x <- min(dt_norm$transformed)

  plot <- ggplot(dt_norm, aes(x = transformed, y = y_text, height = density, fill = binding, color = binding)) +
    { if (n_rows > 16) geom_hline(yintercept = sep_lines, linetype = "dashed", color = "grey40", linewidth = 0.2) } +
    ggridges::geom_ridgeline(scale = 1.5, alpha = 0.3, linewidth = 0.2) +
    scale_x_continuous(trans = piecewise_transform(cut1 = split_x, w1 = left_portion, min_val = min_x),
                       breaks = major_breaks, minor_breaks = minor_breaks, labels = labels_expr) +
    scale_y_discrete(position = "right") +
    scale_color_manual(values = c("TRUE" = "red", "FALSE" = "black")) +
    scale_fill_manual(values = c("TRUE" = "red", "FALSE" = "black")) +
    labs(x = x_title, y = NULL, title = plot_title) +
    coord_cartesian(ylim = c(1, y_max), clip = "off") +
    guides(x = guide_axis(minor.ticks = TRUE)) +
    theme_bw() +
    theme(
      legend.position = "none",
      panel.border = element_rect(color = "black", linewidth = 0.2),
      plot.title = element_text(size = 6, color = "black", hjust = 0.5, vjust = -0.5),
      plot.margin = margin(t = 1, r = 1, b = 1, l = 1, unit = "mm"),
      axis.title.x = element_text(size = 6, color = "black", vjust = 1),
      axis.text.x = element_text(size = 4, color = "black", vjust = 0, margin = margin(t = -0.5, unit = "mm")),
      axis.text.y = if (show_y) element_text(size = 5, color = "black") else element_blank(),
      axis.ticks.x = element_line(color = "black", linewidth = 0.2),
      axis.ticks.y = if (show_y) element_line(color = "black", linewidth = 0.2) else element_blank(),
      panel.grid = element_blank(),
      axis.ticks.length = unit(1.5, "mm"),
      axis.minor.ticks.length = unit(0.75, "mm"))

  return(plot)
}


#' Plot FSC/SSC Live-Gating with Density Contours and Cutoff Segment
#'
#' Generates a flow cytometry live-gating plot using transformed
#' `flowFrame` data. The function overlays sampled outlier events,
#' 2D density contours, and a user-defined polygon gate, with optional
#' visualization of an FSC-A cutoff range.
#'
#' @param ff_trans A `flowFrame` containing transformed flow cytometry data.
#'   Must include `FSC_A` and `SSC_A` parameters.
#' @param fsc_cutoff_0 Numeric. Lower-left bound of the FSC-A cutoff region.
#' @param fsc_cutoff_1 Numeric. Upper-right bound of the FSC-A cutoff region.
#'   If `fsc_cutoff_1 > fsc_cutoff_0`, a dashed segment is drawn.
#' @param gating_coords A data.frame or data.table containing polygon
#'   coordinates defining the live gate, with columns `x` and `y`.
#'
#' @details
#' The function:
#' \itemize{
#'   \item Converts the flowFrame expression matrix to a data.table.
#'   \item Samples 20% of out-of-gate events for background display.
#'   \item Uses `ggplot2` to render outliers, 2D density contours, and the gate.
#'   \item Applies axis breaks in 50k intervals for FSC-A and SSC-A.
#'   \item Optionally draws an FSC-A low/high cutoff region.
#' }
#'
#' @return A `ggplot` object showing FSC-A vs SSC-A live-gating structure,
#' suitable for saving or embedding in reports/QC summaries.
#'
#' @export

plot_live_gating <- function(ff_trans,
                             fsc_cutoff_0 = 20000,
                             fsc_cutoff_1 = 60000,
                             gating_coords)
{

  dt_comp <- data.table::as.data.table(flowCore::exprs(ff_trans))
  sc_breaks <- c(0, 5e4, 10e4, 15e4, 20e4, 25e4)
  sc_labels <- c("0", "50K", "100K", "150K", "200K", "250K")

  # sample 20% outliers for plotting
  set.seed(123)
  dt_outliers_sample <- dt_comp[
    sp::point.in.polygon(FSC_A, SSC_A, gating_coords$x, gating_coords$y) == 0
  ][sample(.N, size = ceiling(0.2 * .N))]

  live_gating_plot <- ggplot(dt_comp, aes(x = FSC_A, y = SSC_A)) +
    geom_point(data = dt_outliers_sample,
                        aes(x = FSC_A, y = SSC_A),
                        color = "grey40", size = 0.2, alpha = 0.6) +
    geom_density_2d(color = "black", linewidth = 0.2, contour_var = "ndensity") +
    geom_path(data = gating_coords, aes(x = x, y = y),
              color = "red", linewidth = 0.5) +
    scale_x_continuous(breaks = sc_breaks, labels = sc_labels) +
    scale_y_continuous(breaks = sc_breaks, labels = sc_labels) +
    labs(x = "FSC-A", y = "SSC-A") +
    theme_bw() +
    theme(
      legend.position = "none",
      panel.border = element_rect(color = "black", linewidth = 0.2),
      panel.grid = element_blank(),
      plot.title = element_text(size = 7, color = "black", hjust = 0.5),
      plot.margin = margin(t = 1, r = 1, b = 1, l = 1, unit = "mm"),
      axis.title = element_text(size = 6, color = "black"),
      axis.text = element_text(size = 5, color = "black"),
      axis.ticks = element_line(color = "black", linewidth = 0.2),
      axis.ticks.length = unit(1.5, "mm")
    )

  if (fsc_cutoff_1 > fsc_cutoff_0)
  {
    live_gating_plot <- live_gating_plot +
      annotate("segment", x = fsc_cutoff_0, y = 0, xend = fsc_cutoff_1, yend = 2^18,
               color = "blue", linetype = "dashed", linewidth = 0.5)
  }

  return(live_gating_plot)
}




#' Fluorescent Protein Histogram Plot with Automatic Cutoff Visualization
#'
#' Generates per-channel histograms of fluorescent protein (FP) intensities for
#' live reporter cell data, displaying both the fluorescence distribution and
#' user-specified cutoff thresholds. The function trims extreme tails for clarity
#' and arranges all FP histograms in a facet grid.
#'
#' @param dt_live A `data.table` or `data.frame` containing raw fluorescence
#'   intensity data for multiple FP channels (columns must include the six
#'   predefined FP names: `"mKelly1"`, `"NowGFP"`, `"hmKeima8.5"`,
#'   `"LSSmOrange"`, `"mTurquoise2"`, and `"EBFP2"`).
#' @param cutoff_df A `data.frame` or `data.table` with columns:
#'   \describe{
#'     \item{channel}{Character names matching the FP channels.}
#'     \item{cutoff}{Numeric cutoff values for each channel.}
#'   }
#' @param FP_ncol Integer specifying the number of columns for facet layout in
#'   the output plot.
#'
#' @details
#' The function performs the following key steps:
#' \enumerate{
#'   \item Converts FP channel data into long format for plotting.
#'   \item Trims the bottom and top 0.2\% of intensity values per channel to remove outliers.
#'   \item Computes per-channel histogram counts and harmonizes y-axis scaling across facets.
#'   \item Adds vertical dashed red lines at user-specified cutoff positions.
#' }
#'
#' X-axis tick marks are transformed using the same tick mapping defined in
#' \code{\link{tick_trans_map}} and labeled with powers of ten using
#' \code{\link{make_power10_labels}}.
#'
#' @return
#' A `ggplot2` object containing faceted histograms of FP fluorescence intensities
#' with indicated cutoff thresholds.
#'
#' @export
plot_FP_cutoff <- function(dt_live,
                           cutoff_df,
                           FP_ncol)
{
  FP_channels <- c("mKelly1", "NowGFP", "hmKeima8.5", "LSSmOrange", "mTurquoise2", "EBFP2")

  cutoff_df$channel <- factor(cutoff_df$channel, levels = FP_channels)

  dt_long <- data.table::melt(
    dt_live[, ..FP_channels],
    measure.vars = FP_channels,
    variable.name = "channel",
    value.name = "value"
  )

  dt_long[, channel := factor(channel, levels = FP_channels)]

  # Trim bottom 0.2% and top 0.2% per channel for plotting purpose only
  dt_long <- dt_long[
    ,
    {
      lower <- stats::quantile(value, probs = 0.002, na.rm = TRUE)
      upper <- stats::quantile(value, probs = 0.998, na.rm = TRUE)
      .SD[value >= lower & value <= upper]
    },
    by = channel
  ]

  tick_map <- tick_trans_map()
  breaks <- tick_map$trans_ticks
  labels <- tick_map$labels[tick_map$major_ticks != ""]
  labels_expr <- make_power10_labels(labels)
  major_breaks <- breaks[tick_map$major_ticks != ""]
  minor_breaks <- breaks[tick_map$major_ticks == ""]

  x_min <- min(dt_long$value, na.rm = TRUE)
  x_max <- max(dt_long$value, na.rm = TRUE)
  global_breaks <- seq(x_min, x_max, length.out = 201)

  hist_counts_dt <- dt_long[, {
    h <- graphics::hist(value, breaks = global_breaks, plot = FALSE,
                        include.lowest = TRUE, right = FALSE)
    .(max_count = max(h$counts))
  }, by = channel]

  ymax <- max(hist_counts_dt$max_count)

  FP_gating_plot <- ggplot(dt_long, aes(x = value)) +
    geom_histogram(bins = 200, fill = "grey60", color = "grey60", linewidth = NA) +
    geom_vline(data = cutoff_df, aes(xintercept = cutoff),
               color = "red", linetype = "dashed", linewidth = 0.5) +
    facet_wrap(~channel, ncol = FP_ncol, scales = "free_x") +
    scale_x_continuous(limits = c(x_min, x_max), breaks = major_breaks,
                       minor_breaks = minor_breaks, labels = labels_expr) +
    scale_y_continuous(expand = expansion(mult = c(0.05, 0))) +
    labs(x = NULL, y = "Count") +
    coord_cartesian(ylim = c(0, ymax), clip = "off") +
    guides(x = guide_axis(minor.ticks = TRUE)) +
    theme_bw() +
    theme(
      legend.position = "none",
      panel.border = element_rect(color = "black", linewidth = 0.2),
      panel.grid = element_blank(),
      panel.spacing.y = unit(0, "mm"),
      plot.margin = margin(t = 1, r = 1, b = 1, l = 1, unit = "mm"),
      axis.title.x = element_text(size = 6, color = "black", vjust = 1),
      axis.title.y = element_text(size = 6, color = "black"),
      axis.text.x = element_text(size = 4, color = "black", vjust = 0, margin = margin(t = 0, unit = "mm")),
      axis.text.y = element_text(size = 5, color = "black"),
      axis.ticks = element_line(color = "black", linewidth = 0.2),
      strip.text = element_text(size = 6, color = "black", vjust = -0.5, hjust = 0.5),
      strip.background = element_blank(),
      axis.ticks.length = unit(1.5, "mm"),
      axis.minor.ticks.length = unit(0.75, "mm"))

  return(FP_gating_plot)
}



