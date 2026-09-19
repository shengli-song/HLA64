
#' Import a compensation matrix into the channel information workbook
#'
#' Reads a compensation matrix from a CSV file and adds or replaces the
#' \code{"Compensation"} worksheet in the supplied channel information
#' workbook.
#'
#' @param channel_info_file Character scalar. Path to an existing Excel
#'   workbook with a \code{"Channels"} worksheet containing a
#'   \code{Naming_in_data} column. This workbook is modified in place.
#' @param compensation_file Character scalar. Path to a compensation
#'   matrix CSV file with column names in the first row and row names in
#'   the first column. If the path is empty or does not exist, the
#'   workbook is left unchanged.
#'
#' @details
#' Channel labels are read without automatic name conversion. Suffixes
#' beginning with \code{" ::"} are removed from row and column names.
#' Names are checked against the aliases in \code{Naming_in_data}, where
#' aliases are separated by \code{"|"}. An otherwise unmatched name is
#' corrected when it has a unique match differing by exactly one
#' underscore-versus-slash character. Remaining unmatched names cause
#' an error.
#'
#' Matrix entries are converted to numeric values and written without
#' rescaling. This function checks channel-name membership; it does not
#' comprehensively validate matrix dimensions or numerical suitability.
#' An empty or nonexistent CSV path does not remove an existing
#' \code{"Compensation"} worksheet.
#'
#' @return Invisibly returns \code{channel_info_file}.
#' @export
#'
incorporate_compensation <- function(channel_info_file,
                                     compensation_file)
{
  if (file.exists(compensation_file)) {
    comp_mat <- read.csv(
      compensation_file,
      row.names = 1,
      check.names = FALSE
    ) |>
      as.matrix()

    storage.mode(comp_mat) <- "numeric"

    colnames(comp_mat) <- sub(" ::.*$", "", colnames(comp_mat))
    rownames(comp_mat) <- sub(" ::.*$", "", rownames(comp_mat))

    channel_info <- openxlsx::read.xlsx(channel_info_file, "Channels")

    valid_channels <- channel_info$Naming_in_data |>
      strsplit("\\|") |>
      unlist() |>
      trimws()

    fix_one_underscore_slash <- function(x, valid_channels) {

      fix_one <- function(name) {

        # keep exact matches
        if (name %in% valid_channels) {
          return(name)
        }

        candidates <- valid_channels[nchar(valid_channels) == nchar(name)]

        is_match <- vapply(candidates, function(candidate) {
          a <- strsplit(name, "", fixed = TRUE)[[1]]
          b <- strsplit(candidate, "", fixed = TRUE)[[1]]

          diff_id <- which(a != b)

          length(diff_id) == 1 &&
            paste0(a[diff_id], b[diff_id]) %in% c("_/", "/_")
        }, logical(1))

        matched <- candidates[is_match]

        if (length(matched) == 1) {
          return(matched)
        }

        name
      }

      vapply(x, fix_one, character(1))
    }

    rownames(comp_mat) <- fix_one_underscore_slash(rownames(comp_mat), valid_channels)
    colnames(comp_mat) <- fix_one_underscore_slash(colnames(comp_mat), valid_channels)

    missing_rows <- setdiff(rownames(comp_mat), valid_channels)
    missing_cols <- setdiff(colnames(comp_mat), valid_channels)

    if (length(missing_rows) > 0 || length(missing_cols) > 0) {
      stop(
        "Some compensation matrix channel names are not found in channel_info:\n",
        "Rows: ", paste(missing_rows, collapse = ", "), "\n",
        "Cols: ", paste(missing_cols, collapse = ", ")
      )
    }

    wb <- openxlsx::loadWorkbook(channel_info_file)

    if ("Compensation" %in% names(wb)) {
      openxlsx::removeWorksheet(wb, "Compensation")
    }

    openxlsx::addWorksheet(wb, "Compensation")

    openxlsx::writeData(
      wb,
      sheet = "Compensation",
      x = comp_mat,
      rowNames = TRUE,
      colNames = TRUE
    )

    openxlsx::saveWorkbook(wb, channel_info_file, overwrite = TRUE)
  }

  invisible(channel_info_file)
}




#' Add or overwrite a worksheet in a workbook
#'
#' This helper function checks whether a worksheet with the given name
#' already exists in a workbook. If it exists and \code{overwrite = TRUE},
#' the worksheet will be removed and replaced. If it does not exist, the
#' worksheet is created. The provided data frame is then written to the
#' worksheet. Optionally, column widths can be auto-adjusted to fit the data.
#'
#' @param wb A \code{Workbook} object created by \code{openxlsx::createWorkbook()}.
#' @param sheet_name A character string specifying the name of the worksheet.
#' @param data_frame A data frame to write into the worksheet.
#' @param overwrite Logical, whether to overwrite an existing sheet
#'   with the same name (default = TRUE).
#' @param auto_width Logical, whether to automatically adjust column widths
#'   based on content (default = TRUE).
#'
#' @export
#' @return The modified workbook object (invisibly).

add_or_rewrite_worksheet <- function(wb,
                                     sheet_name,
                                     data_frame,
                                     overwrite = TRUE,
                                     auto_width = TRUE)
{
  # Remove existing sheet if needed
  if (overwrite && sheet_name %in% openxlsx::sheets(wb)) {
    openxlsx::removeWorksheet(wb, sheet_name)
  }

  # Only add if missing
  if (!(sheet_name %in% openxlsx::sheets(wb))) {
    openxlsx::addWorksheet(wb, sheet_name)
  }

  # Write the data frame
  openxlsx::writeData(wb, sheet_name, data_frame)

  # Auto-adjust column widths if requested
  if (auto_width) {
    openxlsx::setColWidths(wb, sheet = sheet_name, cols = 1:ncol(data_frame), widths = "auto")
  }

  invisible(wb)
}


#' Arrange ggplots with exact column alignment using egg + gtable
#'
#' @param plot_rows A list of rows, where each row is a list of ggplot objects
#' @param row_widths A list of numeric vectors giving widths (null units)
#'   for plots within each row
#' @param row_heights Numeric vector giving heights (null units) for each row
#'
#' @return A gtable object that can be drawn with grid.draw()
#'
#' @examples
#' \dontrun{
#' arranged <- align_plots_exact(
#'   plot_rows = list(
#'     list(p_sup, p_dummy, p_rAb),
#'     list(p_SAB)
#'   ),
#'   row_widths = list(
#'     c(16, 1, 16),
#'     c(33)
#'   ),
#'   row_heights = c(1, 1)
#' )
#' grid::grid.newpage()
#' grid::grid.draw(arranged)
#' }
#' @export
align_plots_exact <- function(plot_rows,
                              row_widths,
                              row_heights = NULL)
{
  stopifnot(
    is.list(plot_rows),
    is.list(row_widths),
    length(plot_rows) == length(row_widths)
  )

  n_rows <- length(plot_rows)

  if (is.null(row_heights)) {
    row_heights <- rep(1, n_rows)
  }

  stopifnot(length(row_heights) == n_rows)

  # Total width must be consistent across rows
  total_widths <- vapply(row_widths, sum, numeric(1))
  if (length(unique(total_widths)) != 1) {
    stop("All rows must sum to the same total width.")
  }
  total_width <- total_widths[1]

  # Build each row
  framed_rows <- vector("list", n_rows)

  for (i in seq_len(n_rows)) {

    plots  <- plot_rows[[i]]
    widths <- row_widths[[i]]

    stopifnot(length(plots) == length(widths))

    framed_plots <- Map(
      function(p, w) {
        grob <- ggplot2::ggplotGrob(p)
        # Manually set clipping for the panel within the ggplot grob
        grob$layout$clip[grob$layout$name == "panel"] <- "off"

        egg::gtable_frame(
          grob,
          width = grid::unit(w, "null")
        )
      },
      plots,
      widths
    )

    row_grob <- Reduce(gridExtra::gtable_cbind, framed_plots)

    # Frame the whole row
    framed_rows[[i]] <- egg::gtable_frame(
      row_grob,
      width  = grid::unit(total_width, "null"),
      height = grid::unit(row_heights[i], "null")
    )

    framed_rows[[i]]$layout$clip <- "off"
  }

  # Stack rows
  combined_grob <- Reduce(gridExtra::gtable_rbind, framed_rows)

  return(combined_grob)
}




#' Replace incorrect minus glyphs with hyphens in a PDF
#'
#' This function post-processes a PDF file generated from R graphics or
#' other sources, replacing all instances of the '/minus' glyph name
#' with '/hyphen' in the PDF's internal text structure. This can
#' resolve issues where fonts or PDF viewers render hyphens incorrectly.
#'
#' @param pdf_filename Character string specifying the path to the PDF file
#'   to be corrected. Must point to an existing file.
#'
#' @return Invisibly returns the path to the processed PDF file.
#'
#' @details
#' The function uses a system call to `sed` to perform an in-place
#' replacement of the glyph names. On macOS, an empty string is passed
#' to the `-i` flag to comply with BSD `sed` syntax. On Linux and Windows,
#' GNU `sed` syntax is used. Ensure that `sed` is installed and available
#' in your system PATH.
#'
#' @examples
#' \dontrun{
#' fix_pdf_hyphens("figure1.pdf")
#' }
#'
#' @export
fix_pdf_hyphens <- function(pdf_filename)
{
  # This function post-processes a generated PDF file
  # to replace all instances of the '/minus' glyph name with '/hyphen'
  # in the PDF's internal text structure.

  if (!file.exists(pdf_filename))
  {
    stop("File not found: ", pdf_filename)
  }

  message(paste("Attempting to fix hyphens in:", pdf_filename))

  if (Sys.info()['sysname'] == "Darwin")
  { # macOS
    # macOS requires an empty string argument for the in-place edit flag (-i '')
    command <- paste0("sed -i '' 's|/minus|/hyphen|g' ", shQuote(pdf_filename))
  } else {
    # Linux and Windows (assuming 'sed' is in the PATH, e.g., via Git Bash)
    command <- paste0("sed -i 's|/minus|/hyphen|g' ", shQuote(pdf_filename))
  }

  # Execute the system command from R
  status <- system(command)

  if (status == 0) {
    message("Hyphen replacement successful.")
  } else {
    warning("Hyphen replacement failed. Check if 'sed' is installed and in your system PATH.")
  }

  invisible(pdf_filename)
}


#' Write a Timestamped Message to a Log File
#'
#' Writes a message to a specified log file with the current timestamp and batch identifier.
#' If `log_file` is `NULL`, no file is written.
#'
#' @param log_file Character or NULL. Path to the log file. If `NULL`, the function only
#'   returns invisibly without writing to a file.
#' @param batch Character. Identifier for the batch to include in the log message.
#' @param message Character. The message to write to the log file.
#'
#' @return
#' Invisibly returns `NULL`.
#'
#' @details
#' The function appends messages to the specified log file. Each log entry is prefixed
#' with the current time (HH:MM:SS) and the batch name.
#'
#' @examples
#' \dontrun{
#' write_log(log_file = "experiment_log.txt", batch = "Batch01", message = "Processing started")
#' }
#'
#' @export

write_log <- function(log_file,
                      batch,
                      message)
{
  now <- function() format(Sys.time(), "%H:%M:%S")

  if (!is.null(log_file)) {

    # ---- Lock file to avoid parallel write collision ----
    lockfile <- paste0(log_file, ".lock")
    lock_obj <- filelock::lock(lockfile)
    on.exit(filelock::unlock(lock_obj), add = TRUE)

    # ---- Write to the shared log ----
    cat(sprintf("[%s] Batch %s: %s\n", now(), batch, message),
        file = log_file, append = TRUE)
  }

  invisible(NULL)
}




#' Start a Background Log Monitor (Cross-Platform)
#'
#' Launches a background process that continuously reads new lines
#' from a shared log file and prints them to the console in real time.
#' The monitor automatically stops when all batches are completed.
#'
#' This version automatically adjusts `stdout` and `stderr` behavior for
#' Windows and Unix-like systems to reduce startup messages while preserving
#' real-time console output.
#'
#' @param log_file Character. Path to the shared log file written by worker processes.
#' @param total_batches Integer. Total number of batches expected to finish.
#' @param interval Numeric. Time interval (in seconds) between log checks. Default is 3.
#'
#' @return A `callr` background process handle. Use `monitor$is_alive()` to check
#'         status or `monitor$kill()` to stop it manually.
#'
#' @export
start_log_monitor <- function(log_file,
                              total_batches,
                              interval = 3)
{

  # Detect OS to set stdout/stderr appropriately
  is_windows <- .Platform$OS.type == "windows"
  stdout_opt <- if (is_windows) "" else "|"     # Real-time output
  stderr_opt <- if (is_windows) "" else "|"

  monitor <- callr::r_bg(
    function(log_file, total_batches, interval) {

      safe_read_lines <- function(path) {
        lockfile <- paste0(path, ".lock")
        lock_obj <- filelock::lock(lockfile)
        on.exit(filelock::unlock(lock_obj), add = TRUE)

        if (file.exists(path)) {
          readLines(path, warn = FALSE)
        } else {
          character(0)
        }
      }

      last_n <- 0

      repeat {

        if (file.exists(log_file)) {

          # ---- Safe, locked read ----
          lines <- safe_read_lines(log_file)
          n_lines <- length(lines)

          # ---- Print only new lines ----
          if (n_lines > last_n) {
            new_lines <- lines[(last_n + 1):n_lines]
            if (length(new_lines) > 0) {
              cat(new_lines, sep = "\n")
              utils::flush.console()
            }
            last_n <- n_lines
          }

          # ---- Count unique finished batches ----
          done_lines <- grep("Finished batch", lines, value = TRUE)
          done_batches <- unique(gsub(".*Batch (\\S+):.*", "\\1", done_lines))

          # ---- Stop condition ----
          if (length(done_batches) >= total_batches) break
        }

        Sys.sleep(interval)
      }
    },

    args = list(
      log_file = log_file,
      total_batches = total_batches,
      interval = interval
    ),

    supervise = TRUE,
    stdout = stdout_opt,
    stderr = stderr_opt
  )

  return(monitor)
}


