
#' Apply fluorescence compensation and rename FCS channels
#'
#' Reads an FCS file, applies a custom matrix from the settings workbook
#' or the spillover matrix embedded in the FCS file, and renames channels
#' according to the workbook's channel mappings.
#'
#' @param fcs_file Character scalar. Path to the input FCS file.
#' @param setting_file Character scalar. Path to an Excel workbook with
#'   a \code{"Channels"} worksheet containing \code{Naming_in_data} and
#'   \code{Channel} columns. An optional \code{"Compensation"} worksheet
#'   contains the custom matrix, with column names in the first row and
#'   row names in the first column.
#'
#' @details
#' Exactly one FCS keyword name must contain uppercase \code{"SPILL"}.
#' Zero or multiple matches cause an error, including when a custom
#' matrix is available, because its channels are compared with those of
#' the embedded spillover matrix.
#'
#' If the compensation worksheet cannot be read, the embedded matrix
#' is used. If the custom matrix's column-name set differs from the FCS
#' spillover channel set, a warning is issued and the embedded matrix is
#' used. Otherwise, the custom matrix is reordered by the FCS spillover
#' channel names and passed to compensation. Supply a numeric square
#' matrix with matching, unique row and column names. Other malformed
#' matrices may raise errors rather than fall back to the embedded matrix.
#'
#' Renaming is performed after compensation using anchored regular
#' expressions constructed from \code{Naming_in_data}; \code{"|"} can
#' separate alternative channel names. A channel is renamed only when
#' exactly one mapping row matches. Otherwise, its original name is kept.
#'
#' @return A compensated \code{flowFrame} with updated channel names.
#' @export

compensation_and_renaming <- function(fcs_file,
                                      setting_file)
{
  ff_data <- flowCore::read.FCS(fcs_file)
  kw <- flowCore::keyword(ff_data)

  spill_key <- grep("SPILL", names(kw), value = TRUE)

  if (length(spill_key) == 1) {
    spill <- kw[[spill_key]]
  } else if (length(spill_key) > 1) {
    stop("More than one possible spillover matrix keywords found: ", paste(spill_key, collapse = ", "))
  } else {
    stop("No spillover matrix found in FCS keywords.")
  }

  fluor_channels <- colnames(spill)

  custom_comp <- FALSE

  comp_raw <- tryCatch(
    openxlsx::read.xlsx(setting_file, sheet = "Compensation", colNames = FALSE),
    error = function(e) NULL
  )

  if (!is.null(comp_raw)) {

    true_colnames <- as.character(unlist(comp_raw[1, -1]))
    true_rownames <- as.character(unlist(comp_raw[-1, 1]))

    comp_mat <- as.matrix(comp_raw[-1, -1])
    storage.mode(comp_mat) <- "numeric"

    colnames(comp_mat) <- true_colnames
    rownames(comp_mat) <- true_rownames

    # ---- Check channel names ----
    comp_channels <- colnames(comp_mat)

    if (setequal(fluor_channels, comp_channels)) {
      comp_mat <- comp_mat[fluor_channels, fluor_channels]
      comp <- flowCore::compensation(comp_mat)
      custom_comp <- TRUE
    } else {

      warning(
        "Custom compensation sheet found but channel names do not match FCS.\n",
        "Using FCS spill instead.\n",
        "In comp only: ", paste(setdiff(comp_channels, fluor_channels), collapse=", "), "\n",
        "In FCS only: ", paste(setdiff(fluor_channels, comp_channels), collapse=", ")
      )
    }
  }

  if (!custom_comp) {

    comp <- flowCore::compensation(spill)
  }

  ff_comp <- flowCore::compensate(ff_data, comp)

  current_names <- flowCore::colnames(flowCore::exprs(ff_comp))

  channel_naming <- openxlsx::read.xlsx(setting_file, sheet = "Channels")

  mapped_names <- sapply(current_names, function(x) {
    match_idx <- which(sapply(channel_naming$Naming_in_data, function(y)
      grepl(paste0("^(", y, ")$"), x)))

    if (length(match_idx) == 1) {
      channel_naming$Channel[match_idx]
    } else {
      x
    }
  })

  flowCore::colnames(ff_comp) <- mapped_names

  return(ff_comp)
}






#' Apply logicle transformation to fluorescent protein channels
#'
#' Applies a standard logicle transformation to a predefined set of
#' fluorescent protein (FP) channels in a compensated \code{flowFrame}.
#'
#' @param ff_comp A compensated \code{flowFrame} object.
#'
#' @details
#' The transformation is applied to the channels
#' \code{mKelly1}, \code{NowGFP}, \code{hmKeima8.5}, \code{LSSmOrange},
#' \code{mTurquoise2}, and \code{EBFP2} using \code{flowCore::logicleTransform}.
#' The transform parameters are fixed (t = 2^18, w = 0.5, m = 4.5, a = 0).
#'
#' @return
#' A \code{flowFrame} object with logicle-transformed fluorescent protein channels.
#'
#' @export
transform_FP <- function(ff_comp)
{
  FP_channels <- c("mKelly1", "NowGFP", "hmKeima8.5", "LSSmOrange", "mTurquoise2", "EBFP2")

  # Create a named list of logicle transforms
  trans_list <- flowCore::transformList(
    FP_channels,
    stats::setNames(
      lapply(FP_channels, function(ch) flowCore::logicleTransform(t = 2^18, w = 0.5, m = 4.5, a = 0)),
      FP_channels
    )
  )

  ff_trans <- flowCore::transform(ff_comp, trans_list)

  return(ff_trans)
}





#' Compute fluorescent protein cutoffs
#'
#' Computes cutoffs for a predefined set of fluorescent protein channels
#' in a live-cell dataset using a mixture model approach.
#'
#' @param dt_live A \code{data.table} or \code{data.frame} containing
#'   live-cell events with fluorescent protein channels.
#' @param overlap_threshold Maximum allowed density overlap for Gaussian
#'   mixture-based cutoff estimation (passed to \code{find_cutoff}).
#'
#' @details
#' Cutoffs are estimated for the channels:
#' \code{mKelly1}, \code{NowGFP}, \code{hmKeima8.5}, \code{LSSmOrange},
#' \code{mTurquoise2}, and \code{EBFP2} using \code{find_cutoff}.
#' The returned data.frame includes the channel name and the estimated cutoff.
#'
#' @return
#' A \code{data.frame} with columns:
#' \itemize{
#'   \item \code{channel}: Channel name (factor with levels in FP order)
#'   \item \code{cutoff}: Numeric cutoff value
#' }
#'
#' @export
get_FP_cutoffs <- function(dt_live,
                           overlap_threshold = 0.05)
{
  FP_channels <- c("mKelly1", "NowGFP", "hmKeima8.5", "LSSmOrange", "mTurquoise2", "EBFP2")

  cutoff_df <- data.frame(channel = FP_channels, cutoff = 0)

  for (i in seq_along(FP_channels))
  {
    ch <- FP_channels[i]
    cutoff_df$cutoff[i] <- find_cutoff(dt_live[[ch]], overlap_threshold = overlap_threshold)
  }

  cutoff_df <- cutoff_df %>%
    dplyr::mutate(channel = factor(channel, levels = FP_channels))

  return(cutoff_df)
}





#' Demultiplex fluorescent protein signals and compute MFI
#'
#' Converts per-cell fluorescent protein signals into a barcode, computes
#' mean fluorescence intensity (MFI) per barcode for a binding channel,
#' and applies thresholds relative to line and control antibodies.
#'
#' @param dt_live A \code{data.table} containing live-cell events with
#'   fluorescent protein channels.
#' @param cutoff_df Data frame with columns \code{channel} and \code{cutoff},
#'   defining FP cutoffs for barcode construction.
#' @param binding_ch Name of the binding channel for which MFI is computed.
#' @param ctrl_Ab Data frame with control antibody MFIs; if empty, \code{dt_live}
#'   MFIs are used.
#' @param threshold_line Numeric multiplier for line-based control thresholds.
#' @param threshold_Ab Numeric multiplier for control antibody thresholds.
#' @param min_MFI_diff Minimum MFI difference to consider as binding.
#'
#' @details
#' Each cell is assigned a barcode based on whether its fluorescent protein
#' signals exceed cutoffs. MFI for the binding channel is calculated per
#' barcode, compared to line and control antibody thresholds, and a logical
#' binding indicator is returned. The function also applies a logicle
#' transform to the binding channel for visualization purposes.
#'
#' @return
#' A \code{data.table} containing the original per-cell data, barcode,
#' MFI per barcode, and binding indicator, with the binding channel
#' logicle-transformed.
#'
#' @export
demultiplex_MFI <- function(dt_live,
                            cutoff_df,
                            binding_ch,
                            ctrl_Ab = data.frame(),
                            threshold_line = 1,
                            threshold_Ab = 1,
                            min_MFI_diff = 40)
{
  # --- Safety checks ---
  if (!inherits(dt_live, "data.table")) {
    stop("dt_live must be a data.table.")
  }
  if (!all(c("channel", "cutoff") %in% colnames(cutoff_df))) {
    stop("cutoff_df must contain columns: 'channel' and 'cutoff'.")
  }
  if (!binding_ch %in% colnames(dt_live)) {
    stop(paste("Binding channel", binding_ch, "not found in dt_live."))
  }

  # --- 1. Apply cutoffs for each FP channel ---
  FP_channels <- cutoff_df$channel
  for (ch in FP_channels) {
    cutoff <- cutoff_df$cutoff[cutoff_df$channel == ch]
    col_pos <- paste0(ch, "_pos")
    dt_live[, (col_pos) := get(ch) > cutoff]
  }

  # --- 2. Construct barcode per cell ---
  barcode_cols <- paste0(FP_channels, "_pos")
  dt_live[, barcode := do.call(paste0, lapply(.SD, as.integer)), .SDcols = barcode_cols]

  # --- 3. Compute MFI for binding channel per barcode (vectorized) ---
  mfi_df <- dt_live[, .(MFI = stats::median(get(binding_ch), na.rm = TRUE)), by = barcode]

  # --- 4. Merge with control Ab info ---
  if (nrow(ctrl_Ab) == 0) ctrl_Ab <- mfi_df
  ctrl_Ab <- ctrl_Ab %>% dplyr::rename(ctrl_Ab_MFI = MFI)
  mfi_df <- mfi_df %>% dplyr::left_join(ctrl_Ab, by = "barcode")

  # --- 5. Compute line controls (fixed 6-FP design) ---
  line_ctrl_neg <- mfi_df$MFI[mfi_df$barcode == "000000"]
  line_ctrl_pos <- mfi_df$MFI[mfi_df$barcode == "111111"]

  mfi_df <- mfi_df %>%
    dplyr::mutate(
      ctrl_line_MFI = ifelse(substr(barcode, 1, 2) %in% c("00", "01"),
                             line_ctrl_neg, line_ctrl_pos),
      binding = (MFI > ctrl_line_MFI + pmax(min_MFI_diff, ctrl_line_MFI) * threshold_line) &
        (MFI > ctrl_Ab_MFI + pmax(min_MFI_diff, ctrl_Ab_MFI) * threshold_Ab)
    )

  # --- 6. Map binding results back to single-cell data ---
  coloring <- mfi_df %>%
    dplyr::select(barcode, MFI, binding) %>%
    data.table::as.data.table()
  dt_live <- coloring[dt_live, on = "barcode"]

  # --- 7. Logicle transform for visualization ---
  trans_ch <- data.table::as.data.table(logicle_trans_map(dt_live[[binding_ch]], "transformed"))
  dt_live <- dt_live[trans_ch, on = stats::setNames("raw", binding_ch)]

  return(dt_live)
}





#' Compute MFI and 99th Percentile Fluorescence Intensity per FP Barcode#'
#'
#' This function performs compensation, fluorescence protein (FP) transformation,
#' live cell gating, and demultiplexing based on predefined FP cutoffs.
#' It then calculates the median fluorescence intensity (MFI) and the 99th percentile
#' fluorescence intensity (FI99) of the specified binding channel for each barcode.
#'
#' @param sample_file Path to the input FCS file.
#' @param setting_file Path to the Excel file containing assay settings.
#'   Must include sheets named `"Live_gating_coords"` and `"FP_cutoffs"`.
#' @param binding_ch Character string specifying the fluorescence channel
#'   used to quantify antigen binding (default = `"PE"`).
#'
#' @details
#' The six FP channels used for demultiplexing are hard-coded as:
#' `mKelly1`, `NowGFP`, `hmKeima8.5`, `LSSmOrange`, `mTurquoise2`, and `EBFP2`.
#' Transformation parameters are fixed as `t = 2^18`, `w = 0.5`, `m = 4.5`, and `a = 0`
#' using the `flowCore::logicleTransform()` function.
#'
#' @return A `data.table` containing the following columns:
#' \itemize{
#'   \item `barcode`: FP-based barcode identifier.
#'   \item `MFI`: Median fluorescence intensity for the specified binding channel.
#'   \item `FI99`: 99th percentile fluorescence intensity for the specified binding channel.
#' }
#'
#' @export
get_MFI_FI99 <- function(sample_file,
                         setting_file,
                         binding_ch = "PE")
{
  # Read gating coordinates and FP cutoffs
  gating_coords <- openxlsx::read.xlsx(setting_file, "Live_gating_coords")
  cutoff_df     <- openxlsx::read.xlsx(setting_file, "FP_cutoffs")

  # Compensation, FP transformation, and live gating
  ff_comp <- compensation_and_renaming(fcs_file = sample_file, setting_file = setting_file)
  ff_trans <- transform_FP(ff_comp)
  ff_live  <- subset_gate(x = ff_trans, gate_df = gating_coords)

  # Convert to data.table for downstream analysis
  dt_live <- data.table::as.data.table(flowCore::exprs(ff_live))

  # Demultiplex based on FP cutoffs
  dt_live <- demultiplex_MFI(
    dt_live   = dt_live,
    cutoff_df = cutoff_df,
    binding_ch = binding_ch
  )

  # Summarize MFI and FI99 for each barcode
  summary_dt <- dt_live[, .(
    MFI  = stats::median(get(binding_ch), na.rm = TRUE),
    FI99 = stats::quantile(get(binding_ch), 0.99, na.rm = TRUE)
  ), by = barcode][order(barcode)]

  return(summary_dt)
}


