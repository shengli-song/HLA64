# Process and Summarize FCS Sample Data Without Generating Plots

This function processes a folder of FCS samples using a given setting
file, extracts mean fluorescence intensity (MFI) and binding
information, and exports summary tables to Excel. It performs the same
processing steps as the plotting version but omits the generation and
saving of plots.

## Usage

``` r
process_samples_no_plotting(
  sample_folder,
  setting_file,
  name_map_file = "",
  binding_ch = "PE",
  plot_cols = 12,
  export_binding = TRUE,
  export_gating = TRUE,
  x_title = "Anti-hIgG-PE",
  plot_locus = "ABQR"
)
```

## Arguments

- sample_folder:

  Path to folder containing FCS files.

- setting_file:

  Excel file with control settings.

- name_map_file:

  Optional Excel file mapping short names to plot titles.

- binding_ch:

  Name of the binding channel (default: "PE").

- plot_cols:

  Maximum number of columns for grid layout (default: 12).

- export_binding:

  Logical, whether to export binding plots and tables.

- export_gating:

  Logical, whether to include gating plots.

- x_title:

  Label for x-axis in ridge plots.

- plot_locus:

  Character indicating locus for ridge plots.

## Value

A list of three elements:

1.  `plot_list`: list of ggplot2 objects for each sample

2.  `binding_plot_list`: list of ggplot2 objects for binding samples

3.  `gating_plots_list`: list of gating patchwork plots (or NULL)
