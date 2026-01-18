# Demultiplex fluorescent protein signals and compute MFI

Converts per-cell fluorescent protein signals into a barcode, computes
mean fluorescence intensity (MFI) per barcode for a binding channel, and
applies thresholds relative to line and control antibodies.

## Usage

``` r
demultiplex_MFI(
  dt_live,
  cutoff_df,
  binding_ch,
  ctrl_Ab = data.frame(),
  threshold_line = 1,
  threshold_Ab = 1,
  min_MFI_diff = 40
)
```

## Arguments

- dt_live:

  A `data.table` containing live-cell events with fluorescent protein
  channels.

- cutoff_df:

  Data frame with columns `channel` and `cutoff`, defining FP cutoffs
  for barcode construction.

- binding_ch:

  Name of the binding channel for which MFI is computed.

- ctrl_Ab:

  Data frame with control antibody MFIs; if empty, `dt_live` MFIs are
  used.

- threshold_line:

  Numeric multiplier for line-based control thresholds.

- threshold_Ab:

  Numeric multiplier for control antibody thresholds.

- min_MFI_diff:

  Minimum MFI difference to consider as binding.

## Value

A `data.table` containing the original per-cell data, barcode, MFI per
barcode, and binding indicator, with the binding channel
logicle-transformed.

## Details

Each cell is assigned a barcode based on whether its fluorescent protein
signals exceed cutoffs. MFI for the binding channel is calculated per
barcode, compared to line and control antibody thresholds, and a logical
binding indicator is returned. The function also applies a logicle
transform to the binding channel for visualization purposes.
