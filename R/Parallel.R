
#' Parallel Batch Processing of Flow Cytometry Experiments
#'
#' Processes multiple batches of flow cytometry data in parallel using multiple CPU cores.
#' Each batch is processed using its specified control file, internal gating, and plotting
#' settings. Progress is logged to a shared log file with real-time monitoring.
#' 
#' An existing compensation CSV is imported into the channel information
#' workbook before that workbook is copied to each batch folder. Workers
#' use the copied settings files without repeating the CSV import.
#'
#' @param experiment_folder Character. Path to folder containing batch subfolders.
#' @param batch_info_file Character. Excel file with batch metadata (columns: batch, ctrl_file, ctrl_type).
#' @param channel_info_file Character. Path to channel information file.
#' @param compensation_file Character. Optional path to a compensation matrix CSV file.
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
#' @param log_interval Numeric. Interval in seconds for log monitoring (default 3).
#'
#' @return
#' Invisibly returns `NULL`. All results are saved in the respective batch folders,
#' including plots, Excel tables, and a shared progress log file.
#'
#' @details
#' - Uses `furrr` and `future` to run batch processing in parallel.
#' - Each batch folder receives a copy of `channel_info_file` as its settings template.
#' - A background log monitor tracks progress in `_progress_log.txt` inside `experiment_folder`.
#' - After completion, a summary of total elapsed time is printed.
#'
#'
#' @export

process_batches_parallel <- function(experiment_folder,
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
                                     plot_locus = "ABQR",
                                     log_interval = 3)
{
  start_time <- Sys.time()

  incorporate_compensation(channel_info_file, compensation_file)

  batch_info <- openxlsx::read.xlsx(batch_info_file)
  batches <- batch_info %>% dplyr::pull(batch)

  # Copy channel info to each batch folder
  for (batch in batches) {
    batch_folder <- file.path(experiment_folder, batch)
    setting_file <- file.path(batch_folder, paste0("_", basename(batch_folder), "_settings_", binding_ch, ".xlsx"))
    file.copy(channel_info_file, setting_file, overwrite = TRUE)
  }

  cat(sprintf("Multiple-threading processing of %d batches.\n", length(batches)))

  # ---- Shared log file ----
  log_file <- file.path(experiment_folder, "_progress_log.txt")
  if (file.exists(log_file)) file.remove(log_file)

  # ---- Background log monitor (self-stopping) ----
  monitor <- start_log_monitor(log_file, total_batches = length(batches), interval = log_interval)

  # ---- Parallel processing ----
  future::plan(future::multisession, workers = max(1, parallel::detectCores() - 1))

  furrr::future_walk(
    batches,
    function(batch) {

      suppressMessages(
        suppressWarnings(
          utils::capture.output({

            library(HLA64)

            sample_folder <- file.path(experiment_folder, batch)
            ctrl_file <- batch_info$ctrl_file[batch_info$batch == batch]
            ctrl_file <- file.path(sample_folder, ctrl_file)
            ctrl_type <- batch_info$ctrl_type[batch_info$batch == batch]

            process_batch(
              sample_folder = sample_folder,
              ctrl_file = ctrl_file,
              ctrl_type = ctrl_type,
              channel_info_file = "use_settings",   # use pre-copied settings file
              compensation_file = compensation_file,
              binding_ch = binding_ch,
              fsc_cutoff_0 = fsc_cutoff_0,
              fsc_cutoff_1 = fsc_cutoff_1,
              coverage = coverage,
              overlap_threshold = overlap_threshold,
              plot_cols = plot_cols,
              export_binding = export_binding,
              export_gating = export_gating,
              x_title = x_title,
              plot_locus = plot_locus,
              log_file = log_file
            )

            write_log(log_file, batch, "Finished batch.")
          })
        )
      )
    },
    .options = furrr::furrr_options(seed = TRUE)
  )

  monitor$wait(timeout = 5)
  if (monitor$is_alive()) monitor$kill()

  # ---- Wrap-up ----
  end_time <- Sys.time()
  elapsed <- as.numeric(difftime(end_time, start_time, units = "secs"))
  minutes <- floor(elapsed / 60)
  seconds <- round(elapsed %% 60)

  cat(sprintf("\nAll done in %d min %02d sec.\n\n", minutes, seconds))
}



