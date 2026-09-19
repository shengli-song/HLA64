
#' Collect binding information across batches
#'
#' Collects binding logic, batch metadata, FCS files, settings, and plots
#' in a central folder for review and subsequent binding-summary plots.
#'
#' @param experiment_folder Character scalar. Path to the experiment
#'   folder containing batch subfolders.
#' @param batch_info_file Character scalar. Path to the batch metadata
#'   workbook, with columns \code{batch}, \code{ctrl_file}, and
#'   \code{ctrl_type}.
#' @param binding_ch Character scalar. Binding channel. Default is
#'   \code{"PE"}.
#'
#' @details
#' Outputs are collected in \code{_Binding_<binding_ch>} within the
#' experiment folder. The workbook is named
#' \code{_<experiment>_binding_info_<binding_ch>.xlsx}, where
#' \code{<experiment>} is the experiment folder's basename.
#'
#' The workbook contains \code{batch_info}, \code{sample_batch},
#' \code{binding_logic_0}, and \code{binding_logic} worksheets.
#' The two logic worksheets initially contain the same data. Retain
#' \code{binding_logic_0} as the original copy and review or correct
#' \code{binding_logic} for downstream processing. Rerunning this
#' function overwrites the workbook, including any manual corrections.
#'
#' @return Invisibly returns \code{NULL}. Collected files are written
#'   to the binding folder.
#' @export

collect_binding_info <- function(experiment_folder,
                                 batch_info_file,
                                 binding_ch = "PE")
{
  # Read batch info if a file path is provided
  if (is.character(batch_info_file)) {
    batch_info <- openxlsx::read.xlsx(batch_info_file)
  }

  batches <- batch_info$batch

  binding_folder <- base::file.path(experiment_folder, paste0("_Binding_", binding_ch))
  base::dir.create(binding_folder, recursive = TRUE, showWarnings = FALSE)

  binding_logic <- base::data.frame()
  binding_samples <- base::data.frame()

  cat("Collect binding info from: \n")

  for (batch in batches)
  {
    cat(paste0(" ", batch))

    batch_folder <- base::file.path(experiment_folder, batch)
    batch_binding_logic_file <- base::file.path(batch_folder, paste0("_", batch, "_binding_logic_", binding_ch, ".xlsx"))

    if (file.exists(batch_binding_logic_file))
    {
      setting_file <- paste0("_", batch, "_settings_", binding_ch, ".xlsx")

      base::file.copy(from = base::file.path(batch_folder, setting_file),
                      to = base::file.path(binding_folder, setting_file),
                      overwrite = TRUE)

      binding_file <- paste0("_", batch, "_binding_", binding_ch, ".pdf")
      all_plots_file <- paste0("_", batch, "_", binding_ch, ".pdf")

      if (file.exists(base::file.path(batch_folder, binding_file)))
      {
        base::file.copy(from = base::file.path(batch_folder, binding_file),
                        to = base::file.path(binding_folder, binding_file),
                        overwrite = TRUE)
      } else {
        base::file.copy(from = base::file.path(batch_folder, all_plots_file),
                        to = base::file.path(binding_folder, all_plots_file),
                        overwrite = TRUE)
      }

      batch_binding_logic <- openxlsx::read.xlsx(batch_binding_logic_file)

      if (base::ncol(binding_logic) == 0)
      {
        binding_logic <- batch_binding_logic
      } else {
        binding_logic <- dplyr::left_join(binding_logic, batch_binding_logic, by = c("barcode", "allele"))
      }

      batch_binding_samples <- base::setdiff(base::names(batch_binding_logic), c("barcode", "allele")) %>%
        base::sub(".*\\|", "", .) %>%
        base::paste0(".fcs")

      base::file.copy(from = base::file.path(batch_folder, batch_binding_samples),
                      to = base::file.path(binding_folder, batch_binding_samples),
                      overwrite = TRUE)

      batch_binding_df <- base::data.frame(batch = batch, binding_sample = batch_binding_samples)
      binding_samples <- base::rbind(binding_samples, batch_binding_df)
    }

  }

  binding_info_file <- base::file.path(binding_folder,
                                       paste0("_", base::basename(experiment_folder), "_binding_info_", binding_ch, ".xlsx"))
  wb <- openxlsx::createWorkbook()

  wb <- add_or_rewrite_worksheet(wb, "batch_info", batch_info)
  # Worksheet "binding_logic_0" should be manually corrected before further processing
  wb <- add_or_rewrite_worksheet(wb, "binding_logic_0", binding_logic)     # original data as backup
  wb <- add_or_rewrite_worksheet(wb, "sample_batch", binding_samples)
  wb <- add_or_rewrite_worksheet(wb, "binding_logic", binding_logic)       # working datasheet for next step

  openxlsx::saveWorkbook(wb, binding_info_file, overwrite = TRUE)

  cat("\nDone.\n")
}




#' Process binding samples and export combined PDF plots
#'
#' Processes collected binding samples using their batch-specific
#' settings and reviewed binding assignments, generates ridgeline plots,
#' and exports one or more combined PDF files.
#'
#' @param experiment_folder Character scalar. Path to the experiment
#'   folder containing the collected binding information.
#' @param binding_ch Character scalar. Binding channel. Default is
#'   \code{"PE"}.
#' @param x_title Character scalar. X-axis label. Default is
#'   \code{"Anti-hIgG-PE"}.
#' @param plot_cols Positive integer. Maximum number of plot columns
#'   per output file. Default is 12.
#' @param plot_locus Character scalar containing the locus codes to
#'   display: \code{A}, \code{B}, \code{Q} for DQ, and \code{R} for DR.
#'   Default is \code{"ABQR"}.
#'
#' @details
#' Calls \code{process_binding_samples_no_plotting()} and combines its
#' plots with \code{patchwork::wrap_plots()}. The underlying processing
#' sorts \code{binding_logic} and updates \code{pattern_info} in the
#' binding-information workbook.
#'
#' Files are saved in \code{_Binding_<binding_ch>} within the experiment
#' folder. Up to 40 plot rows are saved as
#' \code{_<experiment>_binding_<binding_ch>.pdf}. Larger collections
#' are split into files named
#' \code{_<experiment>_binding_<binding_ch>_partNN_ofMM.pdf}, each with
#' at most 40 rows. At the default 12 columns, each file contains at
#' most 480 sample plots. All plot objects are generated before export.
#'
#' Inspect the exported plots and, if needed, edit \code{binding_logic}
#' in the binding-information workbook and rerun this function.
#'
#' @return Invisibly returns \code{NULL}. PDF files are written to the
#'   binding folder.
#' @export


sort_binding_samples <- function(binding_info_file)
{
  wb <- openxlsx::loadWorkbook(binding_info_file)
  sheets <- base::names(wb)
  logic_sheet <- "binding_logic"

  if (!(logic_sheet %in% sheets)) {
    base::stop('Worksheet "binding_logic" is missing.')
  }

  binding_logic <- openxlsx::read.xlsx(binding_info_file, sheet = logic_sheet)
  binding_samples <- base::setdiff(base::names(binding_logic), c("barcode", "allele"))

  pattern_info <- dplyr::summarise(
    .data = binding_logic,
    dplyr::across(
      .cols = dplyr::all_of(binding_samples),
      .fns = ~ base::paste(.x, collapse = "")
    )
  ) %>%
    tidyr::pivot_longer(
      cols = dplyr::everything(),
      names_to = "sample",
      values_to = "pattern"
    ) %>%
    dplyr::arrange(dplyr::desc(pattern))

  pattern_summary <- pattern_info %>%
    dplyr::distinct(pattern) %>%
    dplyr::mutate(pattern_id = dplyr::row_number()) %>%
    dplyr::left_join(
      dplyr::count(pattern_info, pattern, name = "pattern_size"),
      by = "pattern"
    )

  pattern_info <- dplyr::left_join(pattern_info, pattern_summary, by = "pattern")

  ordered_samples <- dplyr::pull(pattern_info, sample)

  binding_logic <- dplyr::select(binding_logic, "barcode", "allele", dplyr::all_of(ordered_samples))

  wb <- add_or_rewrite_worksheet(wb, "binding_logic", binding_logic)
  wb <- add_or_rewrite_worksheet(wb, "pattern_info", pattern_info)

  openxlsx::saveWorkbook(wb, binding_info_file, overwrite = TRUE)

  return(ordered_samples)
}



#' Process a Single Binding Sample and Generate Ridge Plot
#'
#' This function processes one binding sample from a multiplexed experiment, applies batch-specific
#' gating and fluorescence settings, demultiplexes the fluorescence signals, and generates a ridge plot
#' showing binding profiles across HLA alleles.
#'
#' @param combo_name Character. Combined sample name in the format "plot_title|shortname".
#' @param binding_folder Character. Path to the folder containing binding-related files for the batch.
#' @param binding_ch Character. Fluorescence channel used for binding (default: "PE").
#' @param binding_logic Data frame. Manually curated binding logic for all samples in the batch.
#' @param sample_batch Data frame. Mapping of sample files to batches with columns `batch` and `binding_sample`.
#' @param pattern_info Data frame. Information about binding patterns for each sample including `pattern_id` and `pattern_size`.
#' @param x_title Character. Label for the x-axis in the ridge plot.
#' @param show_allele Logical. Whether to display HLA allele names on the y-axis (default: FALSE).
#' @param plot_locus Character. HLA loci to include in the plot (default: "ABQR").
#'
#' @return
#' A `ggplot` object representing the ridge plot of transformed fluorescence values and binding assignments for the sample.
#'
#' @details
#' - Loads batch-specific settings from an Excel file.
#' - Applies compensation, transformation, and live gating on the flow cytometry data.
#' - Demultiplexes fluorescence intensities based on pre-determined cutoffs.
#' - Integrates the manually curated binding logic.
#' - Generates a ridge plot highlighting positive binding events.
#'
#' @export

process_one_binding_sample <- function(combo_name,
                                       binding_folder,
                                       binding_ch,
                                       binding_logic,
                                       sample_batch,
                                       pattern_info,
                                       x_title,
                                       show_allele,
                                       plot_locus)
{
  shortname <- base::sub(".*\\|", "", combo_name)
  plot_title <- base::sub("\\|.*", "", combo_name)

  batch <- dplyr::filter(sample_batch, binding_sample == base::paste0(shortname, ".fcs")) %>%
    dplyr::pull(batch)

  pattern_info <- dplyr::filter(pattern_info, sample == combo_name)
  pattern_id <- dplyr::pull(pattern_info, pattern_id)
  pattern_size <- dplyr::pull(pattern_info, pattern_size)

  # Load pre-determined batch-specific settings

  setting_file <- base::file.path(binding_folder, base::paste0("_", batch, "_settings_", binding_ch, ".xlsx"))

  gating_coords <- openxlsx::read.xlsx(setting_file, sheet = "Live_gating_coords")
  cutoff_df <- openxlsx::read.xlsx(setting_file, sheet = "FP_cutoffs")
  settings <- openxlsx::read.xlsx(setting_file, sheet = "settings")

  split_x <- dplyr::slice_head(settings, n = 1) %>% dplyr::pull(split_x)

  sample_file <- base::file.path(binding_folder, base::paste0(shortname, ".fcs"))

  # Process sample based on pre-loaded ctrl settings

  ff_comp <- compensation_and_renaming(fcs_file = sample_file, setting_file = setting_file)
  ff_trans <- transform_FP(ff_comp = ff_comp)
  ff_live <- subset_gate(x = ff_trans, gate_df = gating_coords)
  dt_live <- data.table::as.data.table(flowCore::exprs(ff_live))

  dt_live <- demultiplex_MFI(dt_live = dt_live,
                             cutoff_df = cutoff_df,
                             binding_ch = binding_ch)

  # Load pre-determined (and manually checked) binding logic

  data.table::setDT(binding_logic)
  tmp <- binding_logic[, .(barcode, value = get(combo_name))]
  dt_live[tmp, on = "barcode", binding := i.value]

  plot_title <- base::paste0(plot_title, "\n(Pattern ", pattern_id, ", n = ", pattern_size, ")")

  dt_plot <- dt_live[, .(barcode, transformed, binding)]

  demulti_plot <- ridge_plot(dt_plot = dt_plot,
                             plot_title = plot_title,
                             x_title = x_title,
                             split_x = split_x,
                             left_portion = 0.15,
                             show_barcode = FALSE,
                             show_allele = show_allele,
                             plot_locus = plot_locus)

  return(demulti_plot)
}






#' Process All Binding Samples Without Exporting Plots
#'
#' This function processes all binding samples in a given experiment folder, applies batch-specific
#' gating and fluorescence settings, demultiplexes the fluorescence signals, and generates ridge plot
#' objects in memory for further use. No plots are directly exported to files.
#'
#' @param experiment_folder Character. Path to the root folder of the experiment containing batch subfolders.
#' @param binding_ch Character. Fluorescence channel used for binding (default: "PE").
#' @param x_title Character. Label for the x-axis in ridge plots (default: "Anti-hIgG-PE").
#' @param plot_cols Integer. Number of columns to arrange the ridge plots (default: 12).
#' @param plot_locus Character. HLA loci to include in the plots (default: "ABQR").
#'
#' @return
#' A list of `ggplot` objects representing ridge plots of transformed fluorescence values
#' and binding assignments for all processed binding samples.
#'
#' @details
#' - Loads the binding information and batch-specific settings from the binding folder.
#' - Demultiplexes each sample according to manually curated binding logic.
#' - Generates ridge plot objects in memory without saving to PDF.
#' - The function respects the order of samples in the sorted binding list and uses column tails
#'   to determine which plots display allele labels.
#'
#' @examples
#' \dontrun{
#' plot_list <- process_binding_samples_no_plotting(
#'   experiment_folder = "path/to/experiment",
#'   binding_ch = "PE",
#'   x_title = "Anti-hIgG-PE",
#'   plot_cols = 12,
#'   plot_locus = "ABQR"
#' )
#' }
#'
#' @export

process_binding_samples_no_plotting <- function(experiment_folder,
                                                binding_ch = "PE",
                                                x_title = "Anti-hIgG-PE",
                                                plot_cols = 12,
                                                plot_locus = "ABQR")
{
  binding_folder <- base::file.path(experiment_folder, paste0("_Binding_", binding_ch))

  binding_info_file <- base::file.path(binding_folder,
                                       paste0("_", base::basename(experiment_folder), "_binding_info_", binding_ch, ".xlsx"))
  combo_names <- sort_binding_samples(binding_info_file)

  # Check if worksheet "binding_logic" exists
  sheet_names <- openxlsx::getSheetNames(binding_info_file)
  if (!"binding_logic" %in% sheet_names) {
    stop('Worksheet "binding_logic_0" should be copied as "binding_logic" and manually corrected before further processing.')
  }

  binding_logic <- openxlsx::read.xlsx(binding_info_file, sheet = "binding_logic")
  sample_batch <- openxlsx::read.xlsx(binding_info_file, sheet = "sample_batch")
  pattern_info <- openxlsx::read.xlsx(binding_info_file, sheet = "pattern_info")

  n_samples <- base::length(combo_names)
  base::cat("Create binding plots\n")
  base::cat(base::strrep("-", n_samples), n_samples, "binding samples\n")

  n_cols <- base::min(n_samples, plot_cols)
  n_rows <- base::ceiling(n_samples / plot_cols)

  get_col_tails <- function(n, plot_cols)
  {
    if (n < plot_cols) return(n)
    div_n <- base::seq(plot_cols, n, by = plot_cols)
    return(div_n)
  }

  col_tails <- get_col_tails(n_samples, plot_cols)

  # Prepare lists for plots and MFI tables
  plot_list <- base::list()

  # Process each sample
  for (i in seq_along(combo_names))
  {
    combo_name <- combo_names[i]

    if (i == (n_rows - 1) * n_cols + 1)
    {
      x_title_1 <- x_title
    } else {
      x_title_1 <- NULL
    }

    plot <- process_one_binding_sample(combo_name = combo_name,
                                       binding_folder = binding_folder,
                                       binding_ch = binding_ch,
                                       binding_logic = binding_logic,
                                       sample_batch = sample_batch,
                                       pattern_info = pattern_info,
                                       x_title = x_title_1,
                                       show_allele = (i %in% col_tails),
                                       plot_locus = plot_locus)

    plot_list[[i]] <- plot
    base::cat("+")
  }

  base::cat(" done\n\n")

  return(plot_list)
}




#' Process and Export All Binding Samples as Combined PDF
#'
#' This function processes all binding samples in a given experiment folder, applies batch-specific
#' gating and fluorescence settings, demultiplexes the fluorescence signals, generates ridge plot
#' objects, and exports all plots as a single combined PDF.
#'
#' @param experiment_folder Character. Path to the root folder of the experiment containing batch subfolders.
#' @param binding_ch Character. Fluorescence channel used for binding (default: "PE").
#' @param x_title Character. Label for the x-axis in ridge plots (default: "Anti-hIgG-PE").
#' @param plot_cols Integer. Number of columns to arrange the ridge plots in the PDF (default: 12).
#' @param plot_locus Character. HLA loci to include in the plots (default: "ABQR").
#'
#' @return
#' Invisible `NULL`. The function saves a combined PDF of all binding plots to the `_Binding_<channel>` folder
#' in the experiment directory.
#'
#' @details
#' - Calls `process_binding_samples_no_plotting()` to generate the ridge plot objects in memory.
#' - Arranges the plots in a grid layout using `egg::ggarrange`.
#' - Exports all plots to a PDF named `_binding_<channel>.pdf` inside the `_Binding_<channel>` folder.
#' - The number of rows and columns in the PDF is automatically calculated based on the number of samples
#'   and the specified `plot_cols`.
#'
#' @examples
#' \dontrun{
#' process_binding_samples(
#'   experiment_folder = "path/to/experiment",
#'   binding_ch = "PE",
#'   x_title = "Anti-hIgG-PE",
#'   plot_cols = 12,
#'   plot_locus = "ABQR"
#' )
#' }
#'
#' @export

process_binding_samples <- function(experiment_folder,
                                    binding_ch = "PE",
                                    x_title = "Anti-hIgG-PE",
                                    plot_cols = 12,
                                    plot_locus = "ABQR")
{
  plot_list <- process_binding_samples_no_plotting(experiment_folder = experiment_folder,
                                                   binding_ch = binding_ch,
                                                   x_title = x_title,
                                                   plot_cols = plot_cols,
                                                   plot_locus = plot_locus)

  # Save combined plot(s)

  n_samples <- base::length(plot_list)
  max_rows_per_pdf <- 40
  max_plots_per_pdf <- max_rows_per_pdf * plot_cols

  n_total_rows <- base::ceiling(n_samples / plot_cols)

  base::cat("Combine and export all binding plots ...\n")

  binding_folder <- base::file.path(experiment_folder, paste0("_Binding_", binding_ch))

  plot_output_base <- base::file.path(
    binding_folder,
    paste0("_", base::basename(experiment_folder), "_binding_", binding_ch)
  )

  if (n_total_rows <= max_rows_per_pdf) {

    n_cols <- base::min(n_samples, plot_cols)
    n_rows <- base::ceiling(n_samples / plot_cols)

    plot_output <- paste0(plot_output_base, ".pdf")

    grDevices::pdf(
      file = plot_output,
      width = n_cols * 1 + 1,
      height = n_rows * 5,
      pointsize = 12,
      onefile = FALSE
    )

    arranged_plot <- suppressMessages(
      patchwork::wrap_plots(plot_list, ncol = n_cols)
    )

    print(arranged_plot)
    grDevices::dev.off()

  } else {

    plot_chunks <- base::split(
      plot_list,
      base::ceiling(base::seq_along(plot_list) / max_plots_per_pdf)
    )

    n_files <- base::length(plot_chunks)

    for (i in base::seq_along(plot_chunks)) {

      plot_chunk <- plot_chunks[[i]]

      n_chunk_samples <- base::length(plot_chunk)
      n_cols <- base::min(n_chunk_samples, plot_cols)
      n_rows <- base::ceiling(n_chunk_samples / plot_cols)

      plot_output <- paste0(
        plot_output_base,
        "_part",
        base::sprintf("%02d", i),
        "_of",
        base::sprintf("%02d", n_files),
        ".pdf"
      )

      grDevices::pdf(
        file = plot_output,
        width = n_cols * 1 + 1,
        height = n_rows * 5,
        pointsize = 12,
        onefile = FALSE
      )

      arranged_plot <- suppressMessages(
        patchwork::wrap_plots(plot_chunk, ncol = n_cols)
      )

      print(arranged_plot)
      grDevices::dev.off()
    }
  }

  cat("Done.\n\n")
  cat("Double check the exported binding plots.\n")
  cat("If necessary, edit the worksheet 'binding_logic' in the binding_info file and perform this step again.\n\n")

}

