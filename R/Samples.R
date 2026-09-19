
#' Process a single FCS sample using pre-determined control settings
#'
#' Reads a single FCS sample, applies compensation and FP transformation based
#' on pre-determined control settings, performs live gating, demultiplexing,
#' and generates ridge plots. Optionally produces gating plots for QC.
#'
#' @param sample_file Path to the FCS file for this sample.
#' @param setting_file Excel file containing pre-determined control settings
#'   including live gating coordinates, FP cutoffs, and binding channel parameters.
#' @param plot_title Title for plots.
#' @param binding_ch Name of the binding channel (default: "PE").
#' @param x_title Label for the x-axis in ridge plots (default: "Anti-hIgG-PE").
#' @param show_barcode Logical, whether to display barcode labels in ridge plot.
#' @param show_allele Logical, whether to display allele labels in ridge plot.
#' @param export_gating Logical, whether to produce live gating and FP plots.
#' @param left_portion Proportion of the plot allocated to the left margin in ridge plots.
#' @param plot_locus Character indicating the locus for the ridge plot (default: "ABQR").
#'
#' @return A list of four elements:
#' \enumerate{
#'   \item \code{demulti_plot}: ggplot2 object of the demultiplexed ridgeline plot
#'   \item \code{MFI_dt}: data.table summarizing MFI and binding per barcode
#'   \item \code{binding}: logical, TRUE if any cell in sample is positive
#'   \item \code{gating_plots}: patchwork object of live gating and FP cutoff plots (or NULL if \code{export_gating = FALSE})
#' }
#'
#' @export

process_one_sample <- function(sample_file,
                               setting_file,
                               plot_title,
                               binding_ch = "PE",
                               x_title = "Anti-hIgG-PE",
                               show_barcode = FALSE,
                               show_allele = FALSE,
                               export_gating = TRUE,
                               left_portion = 0.15,
                               plot_locus = "ABQR")
{
  # Load pre-determined settings (based on ctrl file)

  gating_coords <- openxlsx::read.xlsx(setting_file, "Live_gating_coords")
  cutoff_df <- openxlsx::read.xlsx(setting_file, "FP_cutoffs")
  settings <- openxlsx::read.xlsx(setting_file, "settings") %>% dplyr::slice_head(n = 1)
  split_x <- settings %>% dplyr::pull(split_x)
  fsc_cutoff_0 <- settings %>% dplyr::pull(fsc_cutoff_0)
  fsc_cutoff_1 <- settings %>% dplyr::pull(fsc_cutoff_1)
  ctrl_Ab <- openxlsx::read.xlsx(setting_file, "Ctrl_MFI")

  # Process sample based on pre-loaded ctrl settings

  ff_comp <- compensation_and_renaming(fcs_file = sample_file, setting_file = setting_file)
  ff_trans <- transform_FP(ff_comp = ff_comp)

  ff_live <- subset_gate(x = ff_trans, gate_df = gating_coords)
  dt_live_0 <- data.table::as.data.table(flowCore::exprs(ff_live))

  dt_live <- demultiplex_MFI(dt_live = dt_live_0,
                             cutoff_df = cutoff_df,
                             binding_ch = binding_ch,
                             ctrl_Ab = ctrl_Ab)

  # Generate ridgeline plot

  dt_plot <- dt_live[, .(barcode, transformed, binding)]

  demulti_plot <- ridge_plot(dt_plot = dt_plot,
                             plot_title = plot_title,
                             x_title = x_title,
                             split_x = split_x,
                             left_portion = left_portion,
                             show_barcode = show_barcode,
                             show_allele = show_allele,
                             plot_locus = plot_locus)

  # Prepare gating_plots

  gating_plots <- NULL

  if(export_gating)
  {

    live_gating_plot <- plot_live_gating(ff_trans = ff_trans,
                                         fsc_cutoff_0 = fsc_cutoff_0,
                                         fsc_cutoff_1 = fsc_cutoff_1,
                                         gating_coords = gating_coords) +
      ggplot2::coord_cartesian(clip = "off") +
      ggplot2::annotate("text", x = 0, y = 2^18, vjust = -1.5, hjust = 0, label = plot_title, size = 10 * 0.352778) +
      ggplot2::theme(plot.margin = margin(t = 8, r = 2, b = 1, l = 3, unit = "mm"))

    FP_gating_plot <- plot_FP_cutoff(dt_live = dt_live_0,
                                     cutoff_df = cutoff_df,
                                     FP_ncol = 3)

    gating_plots <- patchwork::wrap_plots(list(live_gating_plot, FP_gating_plot),
                                          widths = c(1, 2), ncol = 2)
  }

  # Return

  MFI_dt <- dt_live[, .(MFI = stats::median(MFI, na.rm = TRUE),
                        binding = stats::median(as.numeric(binding), na.rm = TRUE)),
                    by = barcode][order(barcode)]

  binding <- as.logical(max(dt_live$binding))

  return(list(demulti_plot, MFI_dt, binding, gating_plots))
}




#' Process and Summarize FCS Sample Data Without Generating Plots
#'
#' This function processes a folder of FCS samples using a given setting file, extracts
#' mean fluorescence intensity (MFI) and binding information, and exports summary
#' tables to Excel. It performs the same processing steps as the plotting version but
#' omits the generation and saving of plots.
#'
#' @param sample_folder Path to folder containing FCS files.
#' @param setting_file Excel file with control settings.
#' @param name_map_file Optional Excel file mapping short names to plot titles.
#' @param binding_ch Name of the binding channel (default: "PE").
#' @param plot_cols Maximum number of columns for grid layout (default: 12).
#' @param export_binding Logical, whether to export binding plots and tables.
#' @param export_gating Logical, whether to include gating plots.
#' @param x_title Label for x-axis in ridge plots.
#' @param plot_locus Character indicating locus for ridge plots.
#'
#' @return A list of three elements:
#' \enumerate{
#'   \item \code{plot_list}: list of ggplot2 objects for each sample
#'   \item \code{binding_plot_list}: list of ggplot2 objects for binding samples
#'   \item \code{gating_plots_list}: list of gating patchwork plots (or NULL)
#' }
#'
#' @export
#'
process_samples_no_plotting <- function(sample_folder,
                                        setting_file,
                                        name_map_file = "",
                                        binding_ch = "PE",
                                        plot_cols = 12,
                                        export_binding = TRUE,
                                        export_gating = TRUE,
                                        x_title = "Anti-hIgG-PE",
                                        plot_locus = "ABQR")
{
  # Get sample files and short names
  samples <- gtools::mixedsort(list.files(path = sample_folder, pattern = "\\.fcs$", full.names = TRUE))
  shortnames <- tools::file_path_sans_ext(basename(samples))
  name_df <- data.frame(sample = samples, shortname = shortnames)

  name_map <- tryCatch(
    {
      openxlsx::read.xlsx(name_map_file)
    },
    error = function(e) {
      warning("Error reading name_map_file: ", conditionMessage(e))
      return(data.frame())
    }
  )

  if (nrow(name_map) > 0 &&
      "shortname" %in% base::colnames(name_map) &&
      dplyr::setequal(name_map$shortname, name_df$shortname) &&
      !any(grepl("plot_title_here", name_map$plot_title, fixed = TRUE)))
  {
    name_df <- dplyr::left_join(name_map, name_df, by = "shortname") %>%
      dplyr::mutate(combo_name = paste(plot_title, shortname, sep = "|"))
  } else {
    name_df <- name_df %>%
      dplyr::mutate(plot_title = shortname, combo_name = shortname)
    warning("Invalid name_map, original file names were used.")
  }

  # Grid layout
  n_samples <- length(samples)
  cat("Create all plots\n")
  cat(strrep("-", n_samples), n_samples, "samples\n")
  n_cols <- min(n_samples, plot_cols)
  n_rows <- ceiling(n_samples / plot_cols)

  get_col_tails <- function(n, plot_cols)
  {
    if (n < plot_cols) return(n)
    div_n <- seq(plot_cols, n, by = plot_cols)
    return(div_n)
  }

  col_tails <- get_col_tails(n_samples, plot_cols)

  # Prepare lists for plots and MFI tables
  plot_list <- list()
  MFI_list <- list()
  gating_plots_list <- list()

  binding_id <- numeric()
  binding_logic_list <- list()
  binding_MFI_list <- list()
  binding_plot_list <- list()


  allele_map <- get_allele_map()
  rev_barcode_order <- rev(unique(allele_map$barcode))
  combo_names <- name_df$combo_name

  # Process each sample
  for (i in 1:nrow(name_df))
  {
    sample_file <- name_df$sample[i]
    shortname <- name_df$shortname[i]
    plot_title <- name_df$plot_title[i]
    combo_name <- name_df$combo_name[i]

    if (i == (n_rows - 1) * n_cols + 1)
    {
      x_title_1 <- x_title
    } else {
      x_title_1 <- NULL
    }

    results <- process_one_sample(sample_file = sample_file,
                                  setting_file = setting_file,
                                  plot_title = plot_title,
                                  binding_ch = binding_ch,
                                  x_title = x_title_1,
                                  show_barcode = FALSE,
                                  show_allele = (i %in% col_tails),
                                  export_gating = export_gating,
                                  left_portion = 0.15,
                                  plot_locus = plot_locus)

    plot_list[[i]] <- results[[1]]
    MFI_info <- results[[2]] %>% dplyr::mutate(shortname = shortname, combo_name = combo_name)
    MFI_list[[i]]  <- MFI_info %>% dplyr::select(combo_name, barcode, MFI)
    gating_plots_list[[i]] <- results[[4]]

    if (results[[3]] & export_binding)
    {
      binding_id <- c(binding_id, i)
      x <- length(binding_id)
      binding_logic_list[[x]] <- MFI_info %>% dplyr::select(combo_name, barcode, binding)
      binding_MFI_list[[x]] <- MFI_info %>% dplyr::select(combo_name, barcode, MFI)
    }

    cat("+")
  }
  cat(" done\n\n")

  cat("Combine and export MFI data ...\n\n")

  MFI_output <- file.path(sample_folder, paste0("_", basename(sample_folder), "_MFI_", binding_ch, ".xlsx"))
  combined_MFI <- data.table::rbindlist(MFI_list)
  combined_MFI$combo_name <- factor(combined_MFI$combo_name, levels = combo_names)
  MFI_wide <- data.table::dcast(combined_MFI, barcode ~ combo_name, value.var = "MFI")
  MFI_wide <- allele_map[MFI_wide, on = "barcode"]
  data.table::setcolorder(MFI_wide, c("barcode", "allele"))
  MFI_wide <- MFI_wide[match(rev_barcode_order, MFI_wide$barcode)]

  openxlsx::write.xlsx(MFI_wide, MFI_output)

  nb <- length(binding_id)
  if (nb > 0)
  {
    combined_binding_logic <- data.table::rbindlist(binding_logic_list)
    combined_binding_logic[, barcode := factor(barcode, levels = rev_barcode_order)]
    wide_binding_logic <- data.table::dcast(combined_binding_logic, combo_name ~ barcode, value.var = "binding")

    wide_binding_logic[, binding_key := do.call(paste0, .SD), .SDcols = rev_barcode_order]
    data.table::setorder(wide_binding_logic, binding_key)
    combo_name_order <- rev(wide_binding_logic$combo_name)
    plot_title_order <- sub("\\|.*", "", combo_name_order)

    logic_wide <- data.table::dcast(combined_binding_logic, barcode ~ combo_name, value.var = "binding")
    logic_wide <- allele_map[logic_wide, on = "barcode"]
    data.table::setcolorder(logic_wide, c("barcode", "allele", combo_name_order))
    logic_wide <- logic_wide[match(rev_barcode_order, logic_wide$barcode)]

    combined_binding_MFI <- data.table::rbindlist(binding_MFI_list)
    binding_MFI_wide <- data.table::dcast(combined_binding_MFI, barcode ~ combo_name, value.var = "MFI")
    binding_MFI_wide <- allele_map[binding_MFI_wide, on = "barcode"]
    data.table::setcolorder(binding_MFI_wide, c("barcode", "allele", combo_name_order))
    binding_MFI_wide <- binding_MFI_wide[match(rev_barcode_order, binding_MFI_wide$barcode)]

    binding_logic_output <- file.path(sample_folder, paste0("_", basename(sample_folder), "_binding_logic_", binding_ch, ".xlsx"))
    binding_MFI_output <- file.path(sample_folder, paste0("_", basename(sample_folder), "_binding_MFI_", binding_ch, ".xlsx"))
    openxlsx::write.xlsx(logic_wide, binding_logic_output)
    openxlsx::write.xlsx(binding_MFI_wide, binding_MFI_output)

    cat("Create binding plots\n")
    cat(strrep("-", nb), nb, "binding samples\n")
    binding_cols <- min(nb, plot_cols)
    binding_rows <- ceiling(nb / plot_cols)
    binding_col_tails <- get_col_tails(nb, plot_cols)

    binding_name_df <- name_df %>%
      dplyr::filter(plot_title %in% plot_title_order) %>%
      dplyr::mutate(plot_title = factor(plot_title, levels = unique(plot_title_order))) %>%
      dplyr::arrange(plot_title)

    for (x in 1:nrow(binding_name_df))
    {
      sample_file <- binding_name_df$sample[x]
      plot_title <- binding_name_df$plot_title[x]

      if (x == (binding_rows - 1) * binding_cols + 1)
      {
        x_title_1 <- x_title
      } else {
        x_title_1 <- NULL
      }

      binding_results <- process_one_sample(sample_file = sample_file,
                                            setting_file = setting_file,
                                            plot_title = plot_title,
                                            binding_ch = binding_ch,
                                            x_title = x_title_1,
                                            show_barcode = FALSE,
                                            show_allele = (x %in% binding_col_tails),
                                            export_gating = FALSE,
                                            left_portion = 0.15,
                                            plot_locus = plot_locus)

      binding_plot_list[[x]] <- binding_results[[1]]
      cat("+")
    }

    cat(" done\n\n")
  }

  return(list(plot_list, binding_plot_list, gating_plots_list))
}




#' Process and Export Multiplex Flow Cytometry Sample Data
#'
#' This function processes a batch of FCS files using the provided setting file,
#' generates summary data tables (MFI and binding results), and exports composite
#' PDF plots for both all samples and binding-positive samples.
#'
#' @param sample_folder Path to the folder containing FCS files.
#' @param setting_file Excel file containing control settings.
#' @param name_map_file Optional Excel file mapping sample names to plot titles.
#' @param binding_ch Name of the binding channel (default: "PE").
#' @param plot_cols Maximum number of columns for layout (default: 12).
#' @param export_binding Logical, whether to export binding plots (default: TRUE).
#' @param export_gating Logical, whether to export gating plots (default: TRUE).
#' @param x_title Label for x-axis in ridge plots (default: "Anti-hIgG-PE").
#' @param plot_locus Character vector indicating locus (default: "ABQR").
#' @param log_file Optional path for logging messages.
#'
#' @return Invisibly returns NULL. Output files are saved in \code{sample_folder}.
#' @export

process_samples <- function(sample_folder,
                            setting_file,
                            name_map_file = "",
                            binding_ch = "PE",
                            plot_cols = 12,
                            export_binding = TRUE,
                            export_gating = TRUE,
                            x_title = "Anti-hIgG-PE",
                            plot_locus = "ABQR",
                            log_file = NULL)
{

  write_log(log_file = log_file, batch = basename(sample_folder), message = "Process samples ...")

  plots_output <- process_samples_no_plotting(sample_folder = sample_folder,
                                              setting_file = setting_file,
                                              name_map_file = name_map_file,
                                              binding_ch = binding_ch,
                                              plot_cols = plot_cols,
                                              export_binding = export_binding,
                                              export_gating = export_gating,
                                              x_title = x_title,
                                              plot_locus = plot_locus)

  plot_list <- plots_output[[1]]
  binding_plot_list <- plots_output[[2]]
  gating_plots_list <- plots_output[[3]]

  n_binding_plots <- length(binding_plot_list)
  n_locus <- sum(stringr::str_detect(plot_locus, c("A", "B", "Q", "R")))
  row_height <- n_locus * 1.2 + 0.2

  if (n_binding_plots > 0)
  {
    n_cols <- min(n_binding_plots, plot_cols)
    n_rows <- ceiling(n_binding_plots / plot_cols)
    plot_width <-  n_cols * 1 + 1
    plot_height <- n_rows * row_height

    cat("Combine and export binding plots ...\n")
    write_log(log_file = log_file, batch = basename(sample_folder), message = "Combine and export binding plots ...")

    binding_output <- file.path(sample_folder, paste0("_", basename(sample_folder), "_binding_", binding_ch, ".pdf"))

    grDevices::pdf(file = binding_output, width = plot_width, height = plot_height, pointsize = 12, onefile = FALSE)

    binding_plot <- suppressMessages(patchwork::wrap_plots(binding_plot_list, ncol = n_cols))
    print(binding_plot)
    grDevices::dev.off()
  }

  n_plots <- length(plot_list)

  if (n_plots > 0)
  {
    n_cols <- min(n_plots, plot_cols)
    n_rows <- ceiling(n_plots / plot_cols)
    plot_width <-  n_cols * 1 + 1
    plot_height <- n_rows * row_height

    cat("Combine and export all plots ...\n")
    write_log(log_file = log_file, batch = basename(sample_folder), message = "Combine and export all plots ...")

    plot_output <- file.path(sample_folder, paste0("_", basename(sample_folder), "_", binding_ch, ".pdf"))

    grDevices::pdf(plot_output, width = plot_width, height = plot_height, pointsize = 12, onefile = FALSE)

    arranged_plot <- suppressMessages(patchwork::wrap_plots(plot_list, ncol = n_cols))
    print(arranged_plot)
    grDevices::dev.off()
  }

  gating_plots_list <- gating_plots_list %>% purrr::discard(is.null)
  n_gating_plots <- length(gating_plots_list)

  if (export_gating & n_gating_plots > 0)
  {
    n_cols <- min(n_gating_plots, 2)
    n_rows <- ceiling(n_gating_plots / 2)
    plot_width <-  n_cols * 5
    plot_height <- n_rows * 2.16

    cat("Combine and export all gating plots ...\n")
    write_log(log_file = log_file, batch = basename(sample_folder), message = "Combine and export all gating plots ...")

    gating_output <- file.path(sample_folder, paste0("_", basename(sample_folder), "_gating.pdf"))

    grDevices::pdf(gating_output, width = plot_width, height = plot_height, pointsize = 12, onefile = FALSE)

    gating_plot <- suppressMessages(patchwork::wrap_plots(gating_plots_list, ncol = 2))
    print(gating_plot)
    grDevices::dev.off()
  }

  cat("Done.\n\n")
}


#' Process Multiplex Samples Against a Control
#'
#' This function automates the full pipeline of analyzing experimental samples
#' against a control FCS file. It first generates a per-batch setting file based
#' on the control sample, then applies these settings to all samples in the
#' specified folder for gating, transformation, demultiplexing, and MFI analysis.
#'
#' @param ctrl_file Path to the control FCS file.
#' @param sample_folder Path to the folder containing sample FCS files.
#' @param channel_info_file Excel file with channel info (or "use_settings" to reuse existing settings).
#' @param compensation_file Character. Optional path to a compensation matrix CSV file.
#' @param name_map_file Optional Excel file mapping sample names to plot titles.
#' @param binding_ch Name of the binding channel (default: "PE").
#' @param fsc_cutoff_0 First FSC cutoff for live gating (default: 20000).
#' @param fsc_cutoff_1 Second FSC cutoff for live gating (default: 60000).
#' @param coverage Fraction of live cells to include in gating (default: 0.85).
#' @param overlap_threshold Threshold for FP cutoff overlap (default: 0.05).
#' @param plot_cols Maximum number of columns for layout (default: 12).
#' @param export_binding Logical, whether to export binding plots (default: TRUE).
#' @param export_gating Logical, whether to export gating plots (default: TRUE).
#' @param x_title X-axis title for ridge plots (default: "Anti-hIgG-PE").
#' @param plot_locus Locus information for plotting (default: "ABQR").
#'
#' @return Invisibly returns NULL. Output files are saved in `sample_folder`.
#' @export

process_samples_against_ctrl <- function(ctrl_file,
                                         sample_folder,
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
  start_time <- Sys.time()

  setting_file <- file.path(sample_folder, paste0("_", basename(sample_folder), "_settings_", binding_ch, ".xlsx"))

  process_ctrl(sample_folder = sample_folder,
               ctrl_file = ctrl_file,
               channel_info_file = channel_info_file,
               compensation_file = compensation_file,
               binding_ch = binding_ch,
               fsc_cutoff_0 = fsc_cutoff_0,
               fsc_cutoff_1 = fsc_cutoff_1,
               coverage = coverage,
               overlap_threshold = overlap_threshold)

  process_samples(sample_folder = sample_folder,
                  setting_file = setting_file,
                  name_map_file = name_map_file,
                  binding_ch = binding_ch,
                  plot_cols = plot_cols,
                  export_binding = export_binding,
                  export_gating = export_gating,
                  x_title = x_title,
                  plot_locus = plot_locus)

  end_time <- Sys.time()
  elapsed <- as.numeric(difftime(end_time, start_time, units = "secs"))
  minutes <- floor(elapsed / 60)
  seconds <- round(elapsed %% 60)

  cat(sprintf("Batch processing completed in %d min %02d sec.\n\n", minutes, seconds))
}

