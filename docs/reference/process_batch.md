# Process a Batch of Reporter Cell Samples with Internal Controls

Coordinates the full analysis workflow for a batch of samples by
establishing internal control-based thresholds, computing fluorescence
cutoffs, and generating both per-sample and combined summary plots.

## Usage

``` r
process_batch(
  sample_folder,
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
  log_file = NULL
)
```

## Arguments

- sample_folder:

  Character. Path to folder containing FCS files.

- ctrl_file:

  Character. Filename of the control sample.

- ctrl_type:

  Character. Type of control: "negative" or other.

- channel_info_file:

  Character. Path to channel information file.

- compensation_file:

  Character. Optional path to a compensation matrix CSV file.

- name_map_file:

  Character. Optional path to name mapping Excel file (default "").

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

- log_file:

  Character or NULL. Path to log file (default NULL).

## Value

Invisible. Processes samples and writes results to files in
`sample_folder`.
