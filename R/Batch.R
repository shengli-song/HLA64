
#' Setup Batch Control and Generate Internal Reference Settings
#'
#' Establishes live gating, fluorescent protein (FP) cutoff thresholds, and
#' per-cell-line control median fluorescence intensity (MFI) values for a batch
#' of reporter samples using a designated control sample. Depending on the
#' control type, reference values are derived either from the control sample
#' itself or from the batch-wide medians.
#'
#' @param sample_folder Character. Path to folder containing FCS files.
#' @param ctrl_file Character. Filename of the control sample.
#' @param ctrl_type Character. Type of control: "negative" or other.
#' @param compensation_file Character scalar. Optional path to a compensation
#'   matrix CSV file. Default is \code{""}. An existing CSV is imported into
#'   the channel information workbook as a \code{"Compensation"} worksheet.
#'   An empty or nonexistent path leaves the workbook unchanged, including
#'   any existing compensation worksheet.
#' @param channel_info_file Character. Path to channel information file.
#' @param binding_ch Character. Fluorescence channel used for binding (default "PE").
#' @param fsc_cutoff_0 Numeric. Lower-left FSC-A cutoff (default 20000).
#' @param fsc_cutoff_1 Numeric. Upper-right FSC-A cutoff (default 60000).
#' @param coverage Numeric. Coverage for control processing (default 0.85).
#' @param overlap_threshold Numeric. Overlap threshold for control processing (default 0.05).
#'
#' @return Invisible. Writes settings and control MFI to Excel file in `sample_folder`.
#'
#' @export

setup_batch_internal_ctrl <- function(sample_folder,
                                      ctrl_file,
                                      ctrl_type,
                                      channel_info_file,
                                      compensation_file = "",
                                      binding_ch = "PE",
                                      fsc_cutoff_0 = 20000,
                                      fsc_cutoff_1 = 60000,
                                      coverage = 0.85,
                                      overlap_threshold = 0.05)
{
  # Get sample files and short names
  samples <- gtools::mixedsort(base::list.files(path = sample_folder, pattern = "\\.fcs$", full.names = TRUE))
  shortnames <- tools::file_path_sans_ext(base::basename(samples))

  n_samples <- length(samples)

  cat("Establish live gate and FP cutoffs using the designated ctrl sample\n")

  process_ctrl(sample_folder = sample_folder,
               ctrl_file = ctrl_file,
               channel_info_file = channel_info_file,
               compensation_file = compensation_file,
               binding_ch = binding_ch,
               fsc_cutoff_0 = fsc_cutoff_0,
               fsc_cutoff_1 = fsc_cutoff_1,
               coverage = coverage,
               overlap_threshold = overlap_threshold)

  setting_file <- file.path(sample_folder, paste0("_", basename(sample_folder), "_settings_", binding_ch, ".xlsx"))

  if (ctrl_type == "negative")
  {
    cat("Establish cell-line-wise ctrl MFI and split_x values based on the designated negative ctrl sample\n")
  } else {
    cat("Establish cell-line-wise ctrl MFI and split_x values based on batch median\n")
    cat(base::strrep("-", n_samples), n_samples, "samples\n")

    summary_list <- list()
    for (i in seq_along(samples))
    {
      sample_file <- samples[i]
      summary_list[[i]] <- get_MFI_FI99(sample_file = sample_file, setting_file = setting_file,
                                        binding_ch = binding_ch)
      cat("+")
    }
    cat(" done\n\n")

    combined_summary <- data.table::rbindlist(summary_list, idcol = "sample")

    median_MFI_dt <- combined_summary[, .(MFI = stats::median(MFI, na.rm = TRUE)), by = barcode][order(barcode)]

    MMM_FI99 <- combined_summary[, .(median_FI99 = stats::median(FI99, na.rm = TRUE)), by = barcode][order(barcode)][
      , .(median_median_FI99 = stats::median(median_FI99, na.rm = TRUE)), by = .(group = substr(barcode, 1, 1))][
        , max(median_median_FI99)]

    split_x <- logicle_trans_map(raw = c(MMM_FI99), trans_col_name = "split_x") %>% dplyr::select(split_x)

    settings <- data.frame(binding_ch = binding_ch,
                           split_x = split_x,
                           fsc_cutoff_0 = fsc_cutoff_0,
                           fsc_cutoff_1 = fsc_cutoff_1)

    wb <- openxlsx::loadWorkbook(setting_file)
    wb <- add_or_rewrite_worksheet(wb, "settings", settings)
    wb <- add_or_rewrite_worksheet(wb, "Ctrl_MFI", median_MFI_dt)
    openxlsx::saveWorkbook(wb, setting_file, overwrite = TRUE)
  }
}



#' Process a Batch of Reporter Cell Samples with Internal Controls
#'
#' Coordinates the full analysis workflow for a batch of samples by establishing
#' internal control-based thresholds, computing fluorescence cutoffs, and
#' generating both per-sample and combined summary plots.
#'
#' @param sample_folder Character. Path to folder containing FCS files.
#' @param ctrl_file Character. Filename of the control sample.
#' @param ctrl_type Character. Type of control: "negative" or other.
#' @param channel_info_file Character. Path to channel information file.
#' @param compensation_file Character. Optional path to a compensation matrix CSV file.
#' @param name_map_file Character. Optional path to name mapping Excel file (default "").
#' @param binding_ch Character. Fluorescence channel used for binding (default "PE").
#' @param fsc_cutoff_0 Numeric. Lower FSC-A cutoff (default 20000).
#' @param fsc_cutoff_1 Numeric. Upper FSC-A cutoff (default 60000).
#' @param coverage Numeric. Coverage for control processing (default 0.85).
#' @param overlap_threshold Numeric. Overlap threshold for control processing (default 0.05).
#' @param plot_cols Integer. Number of columns in plots (default 12).
#' @param export_binding Logical. Whether to export binding results (default TRUE).
#' @param export_gating Logical. Whether to export gating plots (default TRUE).
#' @param x_title Character. X-axis label for plots (default "Anti-hIgG-PE").
#' @param plot_locus Character. Locus to plot, e.g., "ABQR" (default "ABQR").
#' @param log_file Character or NULL. Path to log file (default NULL).
#'
#' @return Invisible. Processes samples and writes results to files in `sample_folder`.
#'
#' @export

process_batch <- function(sample_folder,
                          ctrl_file,
                          ctrl_type,
                          channel_info_file,
                          compensation_file = "",
                          name_map_file = "",
                          binding_ch = "PE",
                          fsc_cutoff_0 = 20000,
                          fsc_cutoff_1 = 60000,
                          coverage = 0.85,
                          overlap_threshold = 0.05,
                          plot_cols = 12,
                          export_binding = TRUE,
                          export_gating = TRUE,
                          x_title = "Anti-hIgG-PE",
                          plot_locus = "ABQR",
                          log_file = NULL)
{

  is_valid_xlsx <- function(path)
  {
    tryCatch({
      openxlsx::read.xlsx(path)
      TRUE
    }, error = function(e) {
      FALSE
    })
  }

  if (is_valid_xlsx(name_map_file)) {
    # keep name_map_file as is
  } else {
    ## Try default
    name_map_file_default <- file.path(sample_folder, "_name_map.xlsx")

    if (is_valid_xlsx(name_map_file_default)) {
      name_map_file <- name_map_file_default
    } else {
      name_map_file <- ""
    }
  }

  write_log(log_file, basename(sample_folder), "Setting up batch-specific internal controls ...")

  setup_batch_internal_ctrl(
    sample_folder = sample_folder,
    ctrl_file = ctrl_file,
    ctrl_type = ctrl_type,
    channel_info_file = channel_info_file,
    compensation_file = compensation_file,
    binding_ch = binding_ch,
    fsc_cutoff_0 = fsc_cutoff_0,
    fsc_cutoff_1 = fsc_cutoff_1,
    coverage = coverage,
    overlap_threshold = overlap_threshold
  )

  setting_file <- file.path(sample_folder, paste0("_", basename(sample_folder), "_settings_", binding_ch, ".xlsx"))

  process_samples(
    sample_folder = sample_folder,
    setting_file = setting_file,
    name_map_file = name_map_file,
    binding_ch = binding_ch,
    plot_cols = plot_cols,
    export_binding = export_binding,
    export_gating = export_gating,
    x_title = x_title,
    plot_locus = plot_locus,
    log_file = log_file
  )
}







#' Process a Single Batch of Flow Cytometry Samples
#'
#' This function processes a single batch of flow cytometry data, including setting up
#' channel information, defining internal controls, and performing sample-level analysis.
#' It creates a batch-specific settings file, invokes downstream processing functions,
#' and reports the elapsed processing time.
#'
#' @param sample_folder Character. Path to folder containing FCS files.
#' @param ctrl_file Character. Filename of the control sample.
#' @param ctrl_type Character. Type of control: "negative" or other.
#' @param channel_info_file Character. Path to channel information file.
#' @param compensation_file Character. Optional path to a compensation matrix CSV file.
#' @param name_map_file Character. Optional path to name mapping Excel file (default "").
#' @param binding_ch Character. Fluorescence channel used for binding (default "PE").
#' @param fsc_cutoff_0 Numeric. Lower FSC-A cutoff (default 20000).
#' @param fsc_cutoff_1 Numeric. Upper FSC-A cutoff (default 60000).
#' @param coverage Numeric. Coverage for control processing (default 0.85).
#' @param overlap_threshold Numeric. Overlap threshold for control processing (default 0.05).
#' @param plot_cols Integer. Number of columns in plots (default 12).
#' @param export_binding Logical. Whether to export binding results (default TRUE).
#' @param export_gating Logical. Whether to export gating plots (default TRUE).
#' @param x_title Character. X-axis label for plots (default "Anti-hIgG-PE").
#' @param plot_locus Character. Locus to plot, e.g., "ABQR" (default "ABQR").
#'
#' @return Invisible. Calls `process_batch()` and prints elapsed time to console.
#'
#' @export

process_one_batch <- function(sample_folder,
                              ctrl_file,
                              ctrl_type,
                              channel_info_file,
                              compensation_file = "",
                              name_map_file = "",
                              binding_ch = "PE",
                              fsc_cutoff_0 = 20000,
                              fsc_cutoff_1 = 60000,
                              coverage = 0.85,
                              overlap_threshold = 0.05,
                              plot_cols = 12,
                              export_binding = TRUE,
                              export_gating = TRUE,
                              x_title = "Anti-hIgG-PE",
                              plot_locus = "ABQR")
{
  start_time <- base::Sys.time()
  cat(paste0("Processing ", base::basename(sample_folder), "\n\n"))

  process_batch(
    sample_folder = sample_folder,
    ctrl_file = ctrl_file,
    ctrl_type = ctrl_type,
    channel_info_file = channel_info_file,
    compensation_file = compensation_file,
    name_map_file = name_map_file,
    binding_ch = binding_ch,
    fsc_cutoff_0 = fsc_cutoff_0,
    fsc_cutoff_1 = fsc_cutoff_1,
    coverage = coverage,
    overlap_threshold = overlap_threshold,
    plot_cols = plot_cols,
    export_binding = export_binding,
    export_gating = export_gating,
    x_title = x_title,
    plot_locus = plot_locus
  )

  # Report elapsed time
  end_time <- base::Sys.time()
  elapsed <- base::as.numeric(base::difftime(end_time, start_time, units = "secs"))
  minutes <- base::floor(elapsed / 60)
  seconds <- base::round(elapsed %% 60)

  cat(sprintf("Batch processing completed in %d min %02d sec.\n\n", minutes, seconds))
}





#' Process Multiple Batches of Flow Cytometry Samples
#'
#' This function processes all batches within an experiment folder based on a batch
#' information Excel file. For each batch, it sets up internal controls, processes
#' the samples, generates plots, and exports results.
#'
#' @param experiment_folder Character. Path to folder containing batch subfolders.
#' @param batch_info_file Character. Excel file containing batch metadata (columns: batch, ctrl_file, ctrl_type).
#' @param channel_info_file Character. Path to channel information file.
#' @param compensation_file Character. Optional path to a compensation matrix CSV file.
#' @param binding_ch Character. Fluorescence channel used for binding (default "PE").
#' @param fsc_cutoff_0 Numeric. Lower-left FSC-A cutoff (default 20000).
#' @param fsc_cutoff_1 Numeric. Upper-right FSC-A cutoff (default 60000).
#' @param coverage Numeric. Coverage for control processing (default 0.85).
#' @param overlap_threshold Numeric. Overlap threshold for control processing (default 0.05).
#' @param plot_cols Integer. Number of columns in plots (default 12).
#' @param export_binding Logical. Whether to export binding results (default TRUE).
#' @param export_gating Logical. Whether to export gating plots (default TRUE).
#' @param x_title Character. X-axis label for plots (default "Anti-hIgG-PE").
#' @param plot_locus Character. Locus to plot, e.g., "ABQR" (default "ABQR").
#'
#' @return Invisible. Processes all batches in the experiment folder.
#'
#' @export

process_batches <- function(experiment_folder,
                            batch_info_file,
                            channel_info_file,
                            compensation_file = "",
                            binding_ch = "PE",
                            fsc_cutoff_0 = 20000,
                            fsc_cutoff_1 = 60000,
                            coverage = 0.85,
                            overlap_threshold = 0.05,
                            plot_cols = 12,
                            export_binding = TRUE,
                            export_gating = TRUE,
                            x_title = "Anti-hIgG-PE",
                            plot_locus = "ABQR")
{
  batch_info <- openxlsx::read.xlsx(batch_info_file)

  for (i in 1:nrow(batch_info))
  {
    batch <- batch_info$batch[i]
    batch_folder <- base::file.path(experiment_folder, batch)

    ctrl_file <- batch_info$ctrl_file[i]
    ctrl_file <- file.path(batch_folder, ctrl_file)
    ctrl_type <- batch_info$ctrl_type[i]

    name_map_file <- file.path(batch_folder, "_name_map.xlsx")

    process_one_batch(
      sample_folder = batch_folder,
      ctrl_file = ctrl_file,
      ctrl_type = ctrl_type,
      channel_info_file = channel_info_file,
      compensation_file = compensation_file,
      name_map_file = name_map_file,
      binding_ch = binding_ch,
      fsc_cutoff_0 = fsc_cutoff_0,
      fsc_cutoff_1 = fsc_cutoff_1,
      coverage = coverage,
      overlap_threshold = overlap_threshold,
      plot_cols = plot_cols,
      export_binding = export_binding,
      export_gating = export_gating,
      x_title = x_title,
      plot_locus = plot_locus
    )
  }

  invisible(NULL)
}

