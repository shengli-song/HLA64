# Process control sample for QC and FP gating (no plotting to device)

Reads a control FCS sample, applies compensation and FP transformations,
performs live gating, estimates fluorescent protein cutoffs,
demultiplexes into 64 populations, generates ridge plots, and saves QC
results to the settings Excel file.

## Usage

``` r
process_ctrl_no_plotting(
  sample_folder,
  ctrl_file,
  channel_info_file,
  compensation_file = "",
  binding_ch = "PE",
  fsc_cutoff_0 = 20000,
  fsc_cutoff_1 = 60000,
  coverage = 0.85,
  overlap_threshold = 0.05,
  show_barcode = FALSE,
  show_allele = TRUE,
  FP_ncol = 2
)
```

## Arguments

- sample_folder:

  Folder containing the control sample and output settings.

- ctrl_file:

  Path to the control FCS file.

- channel_info_file:

  Excel file with channel information. If set to "use_settings",
  existing settings in `sample_folder` are used.

- compensation_file:

  Character. Optional path to a compensation matrix CSV file.

- binding_ch:

  Binding channel name (default: "PE").

- fsc_cutoff_0, fsc_cutoff_1:

  Numeric FSC-A cutoffs for live gating.

- coverage:

  Fraction of events to retain in live gating contour.

- overlap_threshold:

  Maximum density overlap for FP cutoff estimation.

- show_barcode:

  Logical, whether to display barcode labels in ridge plot.

- show_allele:

  Logical, whether to display allele information in ridge plot.

- FP_ncol:

  Number of columns for FP cutoff plots.

## Value

A list of four elements:

1.  `live_gating_plot`: ggplot2 object of FSC-A vs SSC-A gating

2.  `FP_gating_plot`: ggplot2 object of FP cutoff plots

3.  `demulti_plot`: ggplot2 object of ridge plot for demultiplexed
    populations

4.  `dt_live`: data.table of live cells with barcode, MFI, binding info
