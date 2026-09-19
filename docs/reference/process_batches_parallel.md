# Parallel Batch Processing of Flow Cytometry Experiments

Processes multiple batches of flow cytometry data in parallel using
multiple CPU cores. Each batch is processed using its specified control
file, internal gating, and plotting settings. Progress is logged to a
shared log file with real-time monitoring.

## Usage

``` r
process_batches_parallel(
  experiment_folder,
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
  log_interval = 3
)
```

## Arguments

- experiment_folder:

  Character. Path to folder containing batch subfolders.

- batch_info_file:

  Character. Excel file with batch metadata (columns: batch, ctrl_file,
  ctrl_type).

- channel_info_file:

  Character. Path to channel information file.

- compensation_file:

  Character. Optional path to a compensation matrix CSV file.

- binding_ch:

  Character. Fluorescence channel used for binding (default "PE").

- fsc_cutoff_0:

  Numeric. Lower FSC-A cutoff (default 20000).

- fsc_cutoff_1:

  Numeric. Upper FSC-A cutoff (default 60000).

- coverage:

  Numeric. Coverage for control processing (default 0.85).

- overlap_threshold:

  Numeric. Overlap threshold for control processing (default 0.05).

- plot_cols:

  Integer. Number of columns in plots (default 12).

- export_binding:

  Logical. Whether to export binding results (default TRUE).

- export_gating:

  Logical. Whether to export gating plots (default TRUE).

- x_title:

  Character. X-axis label for plots (default "Anti-hIgG-PE").

- plot_locus:

  Character. Locus to plot, e.g., "ABQR" (default "ABQR").

- log_interval:

  Numeric. Interval in seconds for log monitoring (default 3).

## Value

Invisibly returns `NULL`. All results are saved in the respective batch
folders, including plots, Excel tables, and a shared progress log file.

## Details

An existing compensation CSV is imported into the channel information
workbook before that workbook is copied to each batch folder. Workers
use the copied settings files without repeating the CSV import.

- Uses `furrr` and `future` to run batch processing in parallel.

- Each batch folder receives a copy of `channel_info_file` as its
  settings template.

- A background log monitor tracks progress in `_progress_log.txt` inside
  `experiment_folder`.

- After completion, a summary of total elapsed time is printed.
