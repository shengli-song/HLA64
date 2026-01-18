# Process a single FCS sample using pre-determined control settings

Reads a single FCS sample, applies compensation and FP transformation
based on pre-determined control settings, performs live gating,
demultiplexing, and generates ridge plots. Optionally produces gating
plots for QC.

## Usage

``` r
process_one_sample(
  sample_file,
  setting_file,
  plot_title,
  binding_ch = "PE",
  x_title = "Anti-hIgG-PE",
  show_barcode = FALSE,
  show_allele = FALSE,
  export_gating = TRUE,
  left_portion = 0.15,
  plot_locus = "ABQR"
)
```

## Arguments

- sample_file:

  Path to the FCS file for this sample.

- setting_file:

  Excel file containing pre-determined control settings including live
  gating coordinates, FP cutoffs, and binding channel parameters.

- plot_title:

  Title for plots.

- binding_ch:

  Name of the binding channel (default: "PE").

- x_title:

  Label for the x-axis in ridge plots (default: "Anti-hIgG-PE").

- show_barcode:

  Logical, whether to display barcode labels in ridge plot.

- show_allele:

  Logical, whether to display allele labels in ridge plot.

- export_gating:

  Logical, whether to produce live gating and FP plots.

- left_portion:

  Proportion of the plot allocated to the left margin in ridge plots.

- plot_locus:

  Character indicating the locus for the ridge plot (default: "ABQR").

## Value

A list of four elements:

1.  `demulti_plot`: ggplot2 object of the demultiplexed ridgeline plot

2.  `MFI_dt`: data.table summarizing MFI and binding per barcode

3.  `binding`: logical, TRUE if any cell in sample is positive

4.  `gating_plots`: patchwork object of live gating and FP cutoff plots
    (or NULL if `export_gating = FALSE`)
