# Fluorescent Protein Histogram Plot with Automatic Cutoff Visualization

Generates per-channel histograms of fluorescent protein (FP) intensities
for live reporter cell data, displaying both the fluorescence
distribution and user-specified cutoff thresholds. The function trims
extreme tails for clarity and arranges all FP histograms in a facet
grid.

## Usage

``` r
plot_FP_cutoff(dt_live, cutoff_df, FP_ncol)
```

## Arguments

- dt_live:

  A `data.table` or `data.frame` containing raw fluorescence intensity
  data for multiple FP channels (columns must include the six predefined
  FP names: `"mKelly1"`, `"NowGFP"`, `"hmKeima8.5"`, `"LSSmOrange"`,
  `"mTurquoise2"`, and `"EBFP2"`).

- cutoff_df:

  A `data.frame` or `data.table` with columns:

  channel

  :   Character names matching the FP channels.

  cutoff

  :   Numeric cutoff values for each channel.

- FP_ncol:

  Integer specifying the number of columns for facet layout in the
  output plot.

## Value

A `ggplot2` object containing faceted histograms of FP fluorescence
intensities with indicated cutoff thresholds.

## Details

The function performs the following key steps:

1.  Converts FP channel data into long format for plotting.

2.  Trims the bottom and top 0.2\\

3.  Computes per-channel histogram counts and harmonizes y-axis scaling
    across facets.

4.  Adds vertical dashed red lines at user-specified cutoff positions.

X-axis tick marks are transformed using the same tick mapping defined in
[`tick_trans_map`](tick_trans_map.md) and labeled with powers of ten
using [`make_power10_labels`](make_power10_labels.md).
