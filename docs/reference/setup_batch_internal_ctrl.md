# Setup Batch Control and Generate Internal Reference Settings

Establishes live gating, fluorescent protein (FP) cutoff thresholds, and
per-cell-line control median fluorescence intensity (MFI) values for a
batch of reporter samples using a designated control sample. Depending
on the control type, reference values are derived either from the
control sample itself or from the batch-wide medians.

## Usage

``` r
setup_batch_internal_ctrl(
  sample_folder,
  ctrl_file,
  ctrl_type,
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

  Character. Path to folder containing FCS files.

- ctrl_file:

  Character. Filename of the control sample.

- ctrl_type:

  Character. Type of control: "negative" or other.

- channel_info_file:

  Character. Path to channel information file.

- compensation_file:

  Character scalar. Optional path to a compensation matrix CSV file.
  Default is `""`. An existing CSV is imported into the channel
  information workbook as a `"Compensation"` worksheet. An empty or
  nonexistent path leaves the workbook unchanged, including any existing
  compensation worksheet.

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

## Value

Invisible. Writes settings and control MFI to Excel file in
`sample_folder`.
