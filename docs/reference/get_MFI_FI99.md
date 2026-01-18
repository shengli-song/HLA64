# Compute MFI and 99th Percentile Fluorescence Intensity per FP Barcode#'

This function performs compensation, fluorescence protein (FP)
transformation, live cell gating, and demultiplexing based on predefined
FP cutoffs. It then calculates the median fluorescence intensity (MFI)
and the 99th percentile fluorescence intensity (FI99) of the specified
binding channel for each barcode.

## Usage

``` r
get_MFI_FI99(sample_file, setting_file, binding_ch = "PE")
```

## Arguments

- sample_file:

  Path to the input FCS file.

- setting_file:

  Path to the Excel file containing assay settings. Must include sheets
  named `"Live_gating_coords"` and `"FP_cutoffs"`.

- binding_ch:

  Character string specifying the fluorescence channel used to quantify
  antigen binding (default = `"PE"`).

## Value

A `data.table` containing the following columns:

- `barcode`: FP-based barcode identifier.

- `MFI`: Median fluorescence intensity for the specified binding
  channel.

- `FI99`: 99th percentile fluorescence intensity for the specified
  binding channel.

## Details

The six FP channels used for demultiplexing are hard-coded as:
`mKelly1`, `NowGFP`, `hmKeima8.5`, `LSSmOrange`, `mTurquoise2`, and
`EBFP2`. Transformation parameters are fixed as `t = 2^18`, `w = 0.5`,
`m = 4.5`, and `a = 0` using the
[`flowCore::logicleTransform()`](https://rdrr.io/pkg/flowCore/man/logicleTransform.html)
function.
