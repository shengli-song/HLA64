# Process control sample and export QC plots

Wrapper function that calls
[`process_ctrl_no_plotting()`](process_ctrl_no_plotting.md) to process a
control FCS sample and generates PDF plots combining live gating, FP
cutoff, and demultiplexed population ridge plots.

## Usage

``` r
process_ctrl(
  sample_folder,
  ctrl_file,
  channel_info_file,
  compensation_file = "",
  binding_ch = "PE",
  fsc_cutoff_0 = 20000,
  fsc_cutoff_1 = 60000,
  coverage = 0.85,
  overlap_threshold = 0.05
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

## Value

Invisibly returns the path to the exported PDF containing QC plots.
