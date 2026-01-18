# Process and Export Multiplex Flow Cytometry Sample Data

This function processes a batch of FCS files using the provided setting
file, generates summary data tables (MFI and binding results), and
exports composite PDF plots for both all samples and binding-positive
samples.

## Usage

``` r
process_samples(
  sample_folder,
  setting_file,
  name_map_file = "",
  binding_ch = "PE",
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

  Path to the folder containing FCS files.

- setting_file:

  Excel file containing control settings.

- name_map_file:

  Optional Excel file mapping sample names to plot titles.

- binding_ch:

  Name of the binding channel (default: "PE").

- plot_cols:

  Maximum number of columns for layout (default: 12).

- export_binding:

  Logical, whether to export binding plots (default: TRUE).

- export_gating:

  Logical, whether to export gating plots (default: TRUE).

- x_title:

  Label for x-axis in ridge plots (default: "Anti-hIgG-PE").

- plot_locus:

  Character vector indicating locus (default: "ABQR").

- log_file:

  Optional path for logging messages.

## Value

Invisibly returns NULL. Output files are saved in `sample_folder`.
