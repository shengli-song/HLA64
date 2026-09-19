
#' Process control sample for QC and FP gating (no plotting to device)
#'
#' Reads a control FCS sample, applies compensation and FP transformations,
#' performs live gating, estimates fluorescent protein cutoffs, demultiplexes
#' into 64 populations, generates ridge plots, and saves QC results to
#' the settings Excel file.
#'
#' @param sample_folder Folder containing the control sample and output settings.
#' @param ctrl_file Path to the control FCS file.
#' @param channel_info_file Excel file with channel information. If set to
#'   "use_settings", existing settings in \code{sample_folder} are used.
#' @param compensation_file Character. Optional path to a compensation matrix CSV file.
#' @param binding_ch Binding channel name (default: "PE").
#' @param fsc_cutoff_0,fsc_cutoff_1 Numeric FSC-A cutoffs for live gating.
#' @param coverage Fraction of events to retain in live gating contour.
#' @param overlap_threshold Maximum density overlap for FP cutoff estimation.
#' @param show_barcode Logical, whether to display barcode labels in ridge plot.
#' @param show_allele Logical, whether to display allele information in ridge plot.
#' @param FP_ncol Number of columns for FP cutoff plots.
#'
#' @return A list of four elements:
#' \enumerate{
#'   \item \code{live_gating_plot}: ggplot2 object of FSC-A vs SSC-A gating
#'   \item \code{FP_gating_plot}: ggplot2 object of FP cutoff plots
#'   \item \code{demulti_plot}: ggplot2 object of ridge plot for demultiplexed populations
#'   \item \code{dt_live}: data.table of live cells with barcode, MFI, binding info
#' }
#'
#' @export

process_ctrl_no_plotting <- function(sample_folder,
                                     ctrl_file,
                                     channel_info_file,
                                     compensation_file = "",
                                     binding_ch = "PE",
                                     fsc_cutoff_0 = 20000,
                                     fsc_cutoff_1 = 60000,
                                     coverage = 0.85,
                                     overlap_threshold = 0.05,
                                     show_barcode = FALSE,
                                     show_allele = TRUE,
                                     FP_ncol = 2)
{

  setting_file <- file.path(sample_folder, paste0("_", basename(sample_folder), "_settings_", binding_ch, ".xlsx"))




  if (channel_info_file != "use_settings")           # use pre-copied settings file in parallel mode
  {
    incorporate_compensation(channel_info_file, compensation_file)

    base::file.copy(channel_info_file, setting_file, overwrite = TRUE)
  }

  # --- 1. Set standard channel naming and perform compensation ---

  ff_comp <- compensation_and_renaming(fcs_file = ctrl_file, setting_file = setting_file)

  # --- 2. Logicle transform of FP channels ---

  ff_trans <- transform_FP(ff_comp = ff_comp)

  # --- 3. Live gating scatter plot (FSC-A vs SSC-A) ---

  cat("Based on the control sample\n")
  cat("  Set up live gating ...\n")

  gating_coords <- gate_live(x = ff_trans,
                             fsc_cutoff_0 = fsc_cutoff_0,
                             fsc_cutoff_1 = fsc_cutoff_1,
                             coverage = coverage)

  live_gating_plot <- plot_live_gating(ff_trans = ff_trans,
                                       fsc_cutoff_0 = fsc_cutoff_0,
                                       fsc_cutoff_1 = fsc_cutoff_1,
                                       gating_coords = gating_coords) +
    ggplot2::theme(plot.margin = margin(t = 25.4, r = 4, b = 4, l = 25.4, unit = "mm"))

  ff_live <- subset_gate(x = ff_trans, gate_df = gating_coords)
  dt_live <- data.table::as.data.table(flowCore::exprs(ff_live))

  # --- 4. Determine fluorescence cutoffs ---

  cat("  Determine cutoffs for FP channels ...\n")

  cutoff_df <- get_FP_cutoffs(dt_live = dt_live,
                              overlap_threshold = overlap_threshold)

  FP_gating_plot <- plot_FP_cutoff(dt_live = dt_live,
                                   cutoff_df = cutoff_df,
                                   FP_ncol = FP_ncol) +
    ggplot2::theme(plot.margin = margin(t = 4, r = 4, b = 25.4, l = 25.4, unit = "mm"))

  # --- 5. Demultiplexing ---

  cat("  Demultiplex into 64 populations ...\n")

  dt_live <- demultiplex_MFI(dt_live = dt_live,
                             cutoff_df = cutoff_df,
                             binding_ch = binding_ch)

  # --- 6. Ridge plotting ---

  split_x <- dt_live[, .(p99 = stats::quantile(transformed, 0.99, na.rm = TRUE)), by = barcode][
    , .(median_p99 = stats::median(p99, na.rm = TRUE)), by = .(group = substr(barcode, 1, 1))][
      , max(median_p99)]

  dt_plot <- dt_live[, .(barcode, transformed, binding)]
  plot_title <- tools::file_path_sans_ext(basename(ctrl_file))

  demulti_plot <- ridge_plot(dt_plot = dt_plot,
                             plot_title = plot_title,
                             x_title = binding_ch,
                             split_x = split_x,
                             show_barcode = show_barcode,
                             show_allele = show_allele,
                             plot_locus = "ABQR") +
    ggplot2::theme(plot.margin = margin(t = 25.4, r = 25.4, b = 25.4, l = 4, unit = "mm"))

  # --- 7. Save QC results ---
  cat("  Export control QC and setup data ...\n")

  settings <- data.frame(binding_ch = binding_ch,
                         split_x = split_x,
                         fsc_cutoff_0 = fsc_cutoff_0,
                         fsc_cutoff_1 = fsc_cutoff_1)

  MFI_dt <- dt_live[, .(MFI = stats::median(MFI, na.rm = TRUE)), by = barcode][order(barcode)]

  wb <- openxlsx::loadWorkbook(setting_file)
  wb <- add_or_rewrite_worksheet(wb, "Live_gating_coords", gating_coords)
  wb <- add_or_rewrite_worksheet(wb, "FP_cutoffs", cutoff_df)
  wb <- add_or_rewrite_worksheet(wb, "settings", settings)
  wb <- add_or_rewrite_worksheet(wb, "Ctrl_MFI", MFI_dt)
  openxlsx::saveWorkbook(wb, setting_file, overwrite = TRUE)

  return(list(live_gating_plot, FP_gating_plot, demulti_plot, dt_live))
}



#' Process control sample and export QC plots
#'
#' Wrapper function that calls \code{process_ctrl_no_plotting()} to process a
#' control FCS sample and generates PDF plots combining live gating, FP cutoff,
#' and demultiplexed population ridge plots.
#'
#' @param sample_folder Folder containing the control sample and output settings.
#' @param ctrl_file Path to the control FCS file.
#' @param channel_info_file Excel file with channel information. If set to
#'   "use_settings", existing settings in \code{sample_folder} are used.
#' @param compensation_file Character. Optional path to a compensation matrix CSV file.
#' @param binding_ch Binding channel name (default: "PE").
#' @param fsc_cutoff_0,fsc_cutoff_1 Numeric FSC-A cutoffs for live gating.
#' @param coverage Fraction of events to retain in live gating contour.
#' @param overlap_threshold Maximum density overlap for FP cutoff estimation.
#'
#' @return Invisibly returns the path to the exported PDF containing QC plots.
#'
#' @export

process_ctrl <- function(sample_folder,
                         ctrl_file,
                         channel_info_file,
                         compensation_file = "",
                         binding_ch = "PE",
                         fsc_cutoff_0 = 20000,
                         fsc_cutoff_1 = 60000,
                         coverage = 0.85,
                         overlap_threshold = 0.05)
{
  control_output <- process_ctrl_no_plotting(sample_folder = sample_folder,
                                             ctrl_file = ctrl_file,
                                             channel_info_file = channel_info_file,
                                             compensation_file = compensation_file,
                                             binding_ch = binding_ch,
                                             fsc_cutoff_0 = fsc_cutoff_0,
                                             fsc_cutoff_1 = fsc_cutoff_1,
                                             coverage = coverage,
                                             overlap_threshold = overlap_threshold)

  cat("  Export control plots ...\n\n")

  if (length(control_output) < 4) {
    stop("process_ctrl_no_plotting() must return three ggplot objects and one data.table")
  }

  live_gating_plot <- control_output[[1]]
  FP_gating_plot   <- control_output[[2]]
  demulti_plot     <- control_output[[3]]

  ctrl_path <- dirname(normalizePath(ctrl_file))
  ctrl_output <- file.path(ctrl_path, paste0("_ctrl_gating_", binding_ch, ".pdf"))

  grDevices::pdf(file = ctrl_output, width = 8.5, height = 11, pointsize = 12)

  left_col <- patchwork::wrap_plots(
    live_gating_plot,
    FP_gating_plot,
    ncol = 1,
    heights = c(1.5, 2)
  )

  combined_plot <- patchwork::wrap_plots(
    left_col,
    demulti_plot,
    nrow = 1,
    widths = c(2, 1)
  )

  suppressMessages(print(combined_plot))
  grDevices::dev.off()

  invisible(ctrl_output)
}

