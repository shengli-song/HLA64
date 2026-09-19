# Process Multiplex Samples Against a Control

This function automates the full pipeline of analyzing experimental
samples against a control FCS file. It first generates a per-batch
setting file based on the control sample, then applies these settings to
all samples in the specified folder for gating, transformation,
demultiplexing, and MFI analysis.

## Usage

``` r
process_samples_against_ctrl(
  ctrl_file,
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
  plot_locus = "ABQR"
)
```

## Arguments

- ctrl_file:

  Path to the control FCS file.

- sample_folder:

  Path to the folder containing sample FCS files.

- channel_info_file:

  Excel file with channel info (or "use_settings" to reuse existing
  settings).

- compensation_file:

  Character. Optional path to a compensation matrix CSV file.

- name_map_file:

  Optional Excel file mapping sample names to plot titles.

- binding_ch:

  Name of the binding channel (default: "PE").

- fsc_cutoff_0:

  First FSC cutoff for live gating (default: 20000).

- fsc_cutoff_1:

  Second FSC cutoff for live gating (default: 60000).

- coverage:

  Fraction of live cells to include in gating (default: 0.85).

- overlap_threshold:

  Threshold for FP cutoff overlap (default: 0.05).

- plot_cols:

  Maximum number of columns for layout (default: 12).

- export_binding:

  Logical, whether to export binding plots (default: TRUE).

- export_gating:

  Logical, whether to export gating plots (default: TRUE).

- x_title:

  X-axis title for ridge plots (default: "Anti-hIgG-PE").

- plot_locus:

  Locus information for plotting (default: "ABQR").

## Value

Invisibly returns NULL. Output files are saved in `sample_folder`.
