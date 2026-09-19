
#' Copy Example Flow Cytometry Data with Folder Structure Preserved
#'
#' This function copies all example flow cytometry files included in the HLA64
#' package (`inst/extdata/example_flow_data`) into a user-specified folder,
#' preserving the internal subfolder structure. It is useful for testing
#' functions or running tutorials with example datasets.
#'
#' @param example_folder Character. Path to the folder where example data should be copied.
#'   The folder will be created if it does not exist.
#'
#' @return Invisible `NULL`. Files are copied to the specified folder, keeping
#'   the original subfolder hierarchy.
#'
#' @export
get_example_flow_data <- function(example_folder)
{
  extdata_folder <- system.file("extdata", "example_flow_data", package = "HLA64")

  # Create target folder if it doesn't exist
  dir.create(example_folder, recursive = TRUE, showWarnings = FALSE)

  # List all files relative to the extdata folder
  all_files <- list.files(extdata_folder, recursive = TRUE)

  # Copy each file preserving folder structure
  for (f in all_files) {
    src <- file.path(extdata_folder, f)
    dst <- file.path(example_folder, f)
    dir.create(dirname(dst), recursive = TRUE, showWarnings = FALSE)
    file.copy(from = src, to = dst, overwrite = TRUE)
  }

  cat("Example flow data saved to the designated folder.\n\n")

  invisible(NULL)
}





#' Generate a Template Channel Information File for an Experiment
#'
#' Creates a template Excel file (`_channel_info.xlsx`) in the specified selected folder
#' listing all expected flow cytometry channels and their possible alternative names.
#' Optionally, an example FCS file can be used to match the actual channel names in the data.
#'
#' @param selected_folder Character. Path to the folder where the `_channel_info.xlsx` will be created.
#' @param example_sample Character. Path to an example FCS file. If provided, the function attempts
#'   to match the possible channel names with actual names in the FCS file.
#'
#' @return
#' Invisibly returns `NULL`. The main output is the `_channel_info.xlsx` file written to the
#' `selected_folder`.
#'
#' @details
#' - If a channel info file already exists, the function returns with a warning and does not overwrite.
#' - If `example_sample` is provided and valid, the function tries to match channel names from the example
#'   FCS file to the expected names. Unmatched channels are highlighted for manual review.
#' - If no `example_sample` is provided, the possible names are simply written to the "Naming_in_data" column.
#'
#' @examples
#' \dontrun{
#' get_channel_info("path/to/experiment")
#' get_channel_info("path/to/experiment", example_sample = "path/to/sample.fcs")
#' }
#'
#' @export

get_channel_info <- function(selected_folder,
                             example_sample = "")
{
  cat(paste0('selected_folder <- "', selected_folder, '"\n'))
  cat(paste0('example_sample <- "', example_sample, '"\n'))
  cat("HLA64::get_channel_info(selected_folder, example_sample)\n\n")

  out_file <- file.path(selected_folder, "_channel_info.xlsx")
  if (file.exists(out_file))
  {
    warning("channel_info exists in the selected folder. No replacement made.")
    return(invisible(NULL))
  }

  channel_info <- data.frame(
    Channel = c(
      "FSC_A", "SSC_A", "EBFP2", "mTurquoise2", "LSSmOrange",
      "hmKeima8.5", "NowGFP", "mKelly1", "PE", "AF647", "Time"
    ),
    possible_names = c(
      "FSC-A",
      "SSC-A",
      "BV421-A|Violet G_450/50-A|Violet F_450/50-A",
      "BV510-A|BV480-A|Violet F_515/20-A|Violet E_525/50-A",
      "BV570-A|BV605-A|Violet D_610/20-A",
      "BV650-A|Violet C_660/20-A|Violet C_670/30-A",
      "FITC-A|BB515-A|Blue B_515/20-A|GFP-A",
      "PE-Cy5-A|Green C_660/40-A|YGreen B_670/30-A",
      "PE-A|Green E_575/25-A|YGreen D_586/15-A",
      "AF647-A|APC-A|Red C_670/14-A|Alexa Fluor 647-A",
      "Time"
    ),
    stringsAsFactors = FALSE
  )

  is_valid_fcs <- function(file)
  {
    if (!file.exists(file)) return(FALSE)
    tryCatch({
      flowCore::read.FCS(file, transformation = FALSE, which.lines = 1)
      TRUE
    }, error = function(e) {
      FALSE
    }, warning = function(w) {
      FALSE
    })
  }

  cat("A template channel_info Excel file saved to selected folder.\n")

  if (is_valid_fcs(example_sample))
  {
    fcs <- flowCore::read.FCS(example_sample, transformation = FALSE)
    all_ch <- flowCore::colnames(fcs)

    channel_info$Naming_in_data <- purrr::map_chr(channel_info$possible_names, function(possibles) {
      possible_vec <- strsplit(possibles, "\\|")[[1]]
      match_found <- possible_vec[possible_vec %in% all_ch]
      if (length(match_found) > 0) paste(match_found, collapse = "|") else NA_character_
    })

    if (any(is.na(channel_info$Naming_in_data)))
    {
      add_column_flexible <- function(df, vec, colname)
      {
        vec_len <- length(vec)
        df_nrow <- nrow(df)

        # If vector is longer, extend df
        if (vec_len > df_nrow) {
          extra_rows <- vec_len - df_nrow
          df[(df_nrow + 1):vec_len, ] <- NA
        }

        # If vector is shorter, extend vec
        if (vec_len < nrow(df)) {
          vec[(vec_len + 1):nrow(df)] <- NA
        }

        df[[colname]] <- vec
        return(df)
      }

      channel_info <- add_column_flexible(channel_info, all_ch, "all_channels_in_data")
      openxlsx::write.xlsx(channel_info, out_file, sheetName = "Channels")

      missing <- channel_info$Channel[is.na(channel_info$Naming_in_data)]
      stop("No match found for these channels: ", paste(missing, collapse = ", "), "\n",
           'Check the output Excel file manually and update the "Naming_in_data" column before continue.')
    } else {
      channel_info <- dplyr::select(channel_info, -possible_names)
      cat('Matched naming for all channels were found in the example sample and listed in "Naming_in_data" column.\n')
    }
  } else {
    channel_info <- dplyr::rename(channel_info, Naming_in_data = possible_names)
    cat('Possible naming for all channels were listed in "Naming_in_data" column.\n')
    cat('If any issue arises, check and update "Naming_in_data" according to your own data.\n')
  }

  wb <- openxlsx::createWorkbook()
  wb <- add_or_rewrite_worksheet(wb, "Channels", channel_info)
  openxlsx::saveWorkbook(wb, out_file, overwrite = TRUE)

}







#' Generate a Template Name Mapping File for Samples
#'
#' Creates a template Excel file (`_name_map.xlsx`) in the specified selected folder listing all FCS
#' files and a placeholder column for user-defined plot titles. This file is used to control
#' the display titles and order of sample plots in downstream analysis.
#'
#' @param selected_folder Character. Path to the folder containing FCS files for which the name map
#'   template will be created.
#'
#' @return
#' Invisibly returns `NULL`. The main output is the `_name_map.xlsx` file written to the
#' `selected_folder`.
#'
#' @details
#' - If a name map file already exists, the function returns with a warning and does not overwrite.
#' - The `shortname` column automatically lists all FCS file names without the extension.
#' - The `plot_title` column is initialized with `"plot_title_here"` for the user to edit.
#' - The order of rows in the name map file will determine the order of plots in the analysis.
#'
#' @examples
#' \dontrun{
#' get_name_map("path/to/selected_folder")
#' }
#'
#' @export

get_name_map <- function(selected_folder)
{
  cat(paste0('selected_folder <- "', selected_folder, '"\n'))
  cat("HLA64::get_name_map(selected_folder)\n\n")

  out_file <- file.path(selected_folder, "_name_map.xlsx")
  if(file.exists(out_file))
  {
    warning("name_map exists in the selected folder. No replacement made.")
    return(invisible(NULL))
  }

  fcs_files <- list.files(path = selected_folder, pattern = "\\.fcs$", full.names = FALSE)
  shortnames <- tools::file_path_sans_ext(fcs_files)

  name_map <- data.frame(shortname = shortnames, plot_title = "plot_title_here", stringsAsFactors = FALSE)


  openxlsx::write.xlsx(name_map, out_file)

  cat("A template name_map Excel file saved to selected folder.\n")
  cat("Please keep the column names intact and edit the mapping based on your own flow data.\n")
  cat('In column "shortname", all .fcs file names without extension have been automatically listed.\n')
  cat('In column "plot_title", list the titles to be shown on the stacked histogram plots.\n')
  cat('Rearrange the order if needed. The plot list will respect the order in name_map.\n\n')
}



#' Generate a Template Batch Information File for an Experiment
#'
#' Creates a template Excel file (`_batch_info.xlsx`) in the specified selected folder
#' listing all subfolders as batches and designating control FCS files for each batch.
#' This file is used to guide downstream batch processing.
#'
#' @param selected_folder Character. Path to the selected folder containing subfolders
#'   (batches) with FCS files.
#'
#' @return
#' Invisibly returns `NULL`. The main output is the `_batch_info.xlsx` file written to the
#' `selected_folder`.
#'
#' @details
#' - If a batch info file already exists, the function returns with a warning and does not overwrite.
#' - The `batch` column lists the subfolder names.
#' - The `ctrl_file` column lists one of the FCS files in the batch folder, used as a control sample.
#' - The `ctrl_type` column indicates whether the control is for gating (`"gating"`) or negative control (`"negative"`).
#' - The user should edit the `ctrl_file` and `ctrl_type` columns as needed before batch processing.
#'
#' @examples
#' \dontrun{
#' get_batch_info("path/to/selected_folder")
#' }
#'
#' @export

get_batch_info <- function(selected_folder)
{
  cat(paste0('selected_folder <- "', selected_folder, '"\n'))
  cat("HLA64::get_batch_info(selected_folder)\n\n")

  out_file <- file.path(selected_folder, "_batch_info.xlsx")

  # -------------------------------------
  # If file already exists → do nothing
  # -------------------------------------
  if (file.exists(out_file)) {
    warning("batch_info already exists in the selected folder. No replacement made.")
    return(invisible(NULL))
  }

  # -------------------------------------
  # Detect subfolders
  # -------------------------------------
  subfolders <- gtools::mixedsort(
    list.dirs(selected_folder, recursive = FALSE, full.names = FALSE)
  )

  # If no subfolders, do nothing
  if (length(subfolders) == 0) {
    warning("No subfolders found under selected_folder. batch_info not created.")
    return(invisible(NULL))
  }

  batch_info <- data.frame()

  # -------------------------------------
  # Scan each subfolder for FCS files
  # -------------------------------------
  for (subfolder in subfolders) {
    full_path <- file.path(selected_folder, subfolder)

    fcs_files <- gtools::mixedsort(
      list.files(full_path, pattern = "\\.fcs$", full.names = FALSE)
    )

    n_fcs_files <- length(fcs_files)

    if (n_fcs_files > 0) {
      x <- min(n_fcs_files, 2)   # pick 1st if only 1, otherwise 2nd
      entry <- c(subfolder, fcs_files[x], "gating")
      batch_info <- rbind(batch_info, entry)
    }
  }

  # -------------------------------------
  # If no subfolder contains FCS files
  # -------------------------------------
  if (nrow(batch_info) == 0) {
    warning("Found subfolders, but none contain FCS files. batch_info not created.")
    return(invisible(NULL))
  }

  # -------------------------------------
  # Save template
  # -------------------------------------
  colnames(batch_info) <- c("batch", "ctrl_file", "ctrl_type")
  openxlsx::write.xlsx(batch_info, out_file)

  cat("A template batch_info Excel file has been created.\n")
  cat("Please keep the column names intact and edit the batch and control sample names as needed.\n")
  cat('If the control will be used only for gating, set ctrl_type = "gating".\n')
  cat('If the control will be used as a negative binding control, set ctrl_type = "negative".\n')

  return(invisible(out_file))
}



