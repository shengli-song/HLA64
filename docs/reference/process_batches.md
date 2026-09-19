# Process Multiple Batches of Flow Cytometry Samples

This function processes all batches within an experiment folder based on
a batch information Excel file. For each batch, it sets up internal
controls, processes the samples, generates plots, and exports results.

## Usage

``` r
process_batches(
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
  plot_locus = "ABQR"
)
```

## Arguments

- experiment_folder:

  Character. Path to folder containing batch subfolders.

- batch_info_file:

  Character. Excel file containing batch metadata (columns: batch,
  ctrl_file, ctrl_type).

- channel_info_file:

  Character. Path to channel information file.

- compensation_file:

  Character. Optional path to a compensation matrix CSV file.

- binding_ch:

  Character. Fluorescence channel used for binding (default "PE").

- fsc_cutoff_0:

  Numeric. Lower-left FSC-A cutoff (default 20000).

- fsc_cutoff_1:

  Numeric. Upper-right FSC-A cutoff (default 60000).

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

## Value

Invisible. Processes all batches in the experiment folder.
