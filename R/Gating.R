
#' Derive a live-cell gate using FSC–SSC density
#'
#' Computes a two-dimensional kernel density estimate (KDE) on FSC and
#' SSC channels to derive a contour-based live-cell gate covering a
#' specified fraction of events.
#'
#' @param x A \code{flowFrame}, \code{data.frame}, or \code{data.table}
#'   containing FSC and SSC measurements.
#' @param fsc_ch Name of the FSC channel. Default is \code{"FSC_A"}.
#' @param ssc_ch Name of the SSC channel. Default is \code{"SSC_A"}.
#' @param fsc_cutoff_0 Lower FSC cutoff for optional pre-filtering.
#' @param fsc_cutoff_1 Upper FSC cutoff for optional pre-filtering.
#' @param coverage Fraction of events to include within the live gate.
#' @param kde_n Number of grid points used for KDE estimation.
#'
#' @details
#' Events may be optionally pre-filtered using a linear FSC–SSC boundary
#' prior to density estimation. A contour corresponding to the specified
#' coverage is extracted from the KDE and returned as a closed polygon.
#'
#' @return
#' A \code{data.frame} with columns \code{x} and \code{y} defining a
#' closed polygon corresponding to the live-cell gate in FSC–SSC space.
#'
#' @export
gate_live <- function(x,
                      fsc_ch = "FSC_A",
                      ssc_ch = "SSC_A",
                      fsc_cutoff_0 = 20000,
                      fsc_cutoff_1 = 60000,
                      coverage = 0.85,
                      kde_n = 200)
{
  # Step 1: Convert to data.table if flowFrame or data.frame
  if (inherits(x, "flowFrame")) {
    dt <- data.table::as.data.table(flowCore::exprs(x))
  } else if (inherits(x, c("data.frame", "data.table"))) {
    dt <- data.table::as.data.table(x)
  } else stop("Input must be flowFrame or data.table/data.frame")

  stopifnot(all(c(fsc_ch, ssc_ch) %in% colnames(dt)))

  # Step 2: Optional FSC–SSC pre-filter
  if (fsc_cutoff_1 > fsc_cutoff_0) {
    slope <- 2^18 / (fsc_cutoff_1 - fsc_cutoff_0)
    dt <- dt[get(ssc_ch) < slope * (get(fsc_ch) - fsc_cutoff_0)]
  } else {
    warning("fsc_cutoff_1 is no greater than fsc_cutoff_0. No subsetting applied.")
  }

  # Step 3: Compute 2D KDE
  bw_x <- MASS::bandwidth.nrd(dt[[fsc_ch]]) * 1.5  # slightly smoothed
  bw_y <- MASS::bandwidth.nrd(dt[[ssc_ch]]) * 1.5
  kde <- MASS::kde2d(dt[[fsc_ch]], dt[[ssc_ch]], n = kde_n, h = c(bw_x, bw_y))

  # Step 4: Determine density threshold for desired coverage
  dx <- diff(kde$x[1:2])
  dy <- diff(kde$y[1:2])
  z_sorted <- sort(as.vector(kde$z), decreasing = TRUE)
  cdf <- cumsum(z_sorted) * dx * dy
  dens_cutoff <- z_sorted[which.min(abs(cdf - coverage))]

  # Step 5: Extract contour lines
  contour_list <- grDevices::contourLines(kde$x, kde$y, kde$z, levels = dens_cutoff)
  if (length(contour_list) == 0) stop("No contour found at this coverage.")
  contour_coords <- contour_list[[which.max(sapply(contour_list, function(x) length(x$x)))]]

  # Step 6: Close the polygon
  gate_df <- data.frame(
    x = c(contour_coords$x, contour_coords$x[1]),
    y = c(contour_coords$y, contour_coords$y[1])
  )

  return(gate_df)
}





#' Subset events using a polygon gate
#'
#' Subsets flow cytometry events based on a polygon gate defined in
#' FSC–SSC space.
#'
#' @param x A \code{flowFrame}, \code{data.frame}, or \code{data.table}
#'   containing FSC and SSC measurements.
#' @param gate_df A \code{data.frame} defining a closed polygon gate
#'   with columns \code{x} and \code{y}.
#' @param fsc_ch Name of the FSC channel. Default is \code{"FSC_A"}.
#' @param ssc_ch Name of the SSC channel. Default is \code{"SSC_A"}.
#'
#' @details
#' Events are classified as inside or outside the polygon gate using a
#' point-in-polygon test. The output object matches the input type.
#'
#' @return
#' A gated object of the same type as \code{x}:
#' \itemize{
#'   \item \code{flowFrame} if input is a \code{flowFrame}
#'   \item \code{data.table} otherwise
#' }
#'
#' @export
subset_gate <- function(x,
                        gate_df,
                        fsc_ch = "FSC_A",
                        ssc_ch = "SSC_A")
{
  # Convert input to data.table if needed
  if (inherits(x, "flowFrame")) {
    dt <- data.table::as.data.table(flowCore::exprs(x))
    is_ff <- TRUE
  } else if (inherits(x, c("data.frame", "data.table"))) {
    dt <- data.table::as.data.table(x)
    is_ff <- FALSE
  } else stop("Input must be flowFrame or data.table/data.frame")

  stopifnot(all(c(fsc_ch, ssc_ch) %in% colnames(dt)))

  # point-in-polygon
  inside <- sp::point.in.polygon(dt[[fsc_ch]], dt[[ssc_ch]], gate_df$x, gate_df$y) > 0
  dt_gate <- dt[inside]

  # Return same type as input
  if (is_ff) {
    ff_gate <- flowCore::flowFrame(exprs = as.matrix(dt_gate))
    return(ff_gate)
  } else {
    return(dt_gate)
  }
}





#' Estimate a cutoff separating negative and positive populations
#'
#' This function fits a two-component Gaussian mixture model to the trimmed
#' input distribution and computes the intersection between the two normal
#' components as the primary cutoff. If the density at the intersection is
#' too high relative to the global peak (indicating strong overlap), the
#' function automatically falls back to a valley-finding method using kernel
#' density estimation.
#'
#' @param x Numeric vector of values.
#' @param trim Fraction of values trimmed from each tail prior to model
#'   fitting.
#' @param overlap_threshold Maximum allowed density overlap at the cutoff
#'   before falling back to a valley-based estimate.
#'
#' @details
#' The mixture model is fitted using expectation–maximization. If model
#' fitting fails or component overlap is excessive, the median of the
#' input data or a KDE valley between components is used instead.
#'
#' @return
#' A numeric scalar representing the estimated cutoff.
#'
#' @export

find_cutoff <- function(x,
                        trim = 0.01,
                        overlap_threshold = 0.05)
{
  x <- as.numeric(x)
  x <- x[is.finite(x)]

  ## Trim for stable fitting
  lo <- stats::quantile(x, trim/2)
  hi <- stats::quantile(x, 1 - trim/2)
  x_trim <- x[x >= lo & x <= hi]

  set.seed(1)

  tmp <- tempfile()
  sink(tmp)
  fit <- try(mixtools::normalmixEM(x_trim, k = 2, maxit = 2000,
                                   epsilon = 1e-8, verb = FALSE),
             silent = TRUE)
  sink()
  unlink(tmp)

  if(inherits(fit, "try-error")) return(stats::median(x))

  ## Sort components: 1 = negative, 2 = positive
  ord <- order(fit$mu)
  mu <- fit$mu[ord]
  sigma <- fit$sigma[ord]
  lambda <- fit$lambda[ord]

  ## ---------------------------------------------------------
  ## Step 1: intersection cutoff
  ## ---------------------------------------------------------
  intersection_cutoff <- {
    a <- 1/sigma[2]^2 - 1/sigma[1]^2
    b <- -2*mu[2]/sigma[2]^2 + 2*mu[1]/sigma[1]^2
    Cterm <- 2 * log((lambda[1]*sigma[2])/(lambda[2]*sigma[1]))
    c <- mu[2]^2/sigma[2]^2 - mu[1]^2/sigma[1]^2 + Cterm

    if (abs(a) < 1e-12) {
      cutoff <- -c / b
    } else {
      disc <- b^2 - 4*a*c
      if (disc < 0) return(stats::median(x))
      roots <- (-b + c(-1,1)*sqrt(disc)) / (2*a)
      # pick root between means if possible
      candidates <- roots[roots > min(mu) & roots < max(mu)]
      if (length(candidates) >= 1) cutoff <- candidates[1]
      else cutoff <- roots[which.min(abs(roots - mean(mu)))]
    }
    cutoff
  }

  cutoff <- intersection_cutoff

  ## ---------------------------------------------------------
  ## Step 2: Evaluate KDE-based overlap at cutoff
  ## ---------------------------------------------------------
  dens_all <- stats::density(x_trim, n = 512)

  # Peak of the entire distribution
  peak_density <- max(dens_all$y)

  # Density at the cutoff (interpolate to closest KDE point)
  cutoff_density <- dens_all$y[which.min(abs(dens_all$x - cutoff))]

  overlap_ratio <- cutoff_density / peak_density

  ## ---------------------------------------------------------
  ## Step 3: fallback if overlap too high
  ## ---------------------------------------------------------
  if (overlap_ratio > overlap_threshold) {

    if (abs(mu[1] - mu[2]) < 0.5)
      return(stats::median(x))

    dens <- stats::density(x_trim, from = mu[1], to = mu[2], n = 512)
    cutoff_valley <- dens$x[which.min(dens$y)]

    return(as.numeric(cutoff_valley))
  }

  ## otherwise use intersection
  return(as.numeric(cutoff))
}





