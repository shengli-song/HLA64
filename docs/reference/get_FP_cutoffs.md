# Compute fluorescent protein cutoffs

Computes cutoffs for a predefined set of fluorescent protein channels in
a live-cell dataset using a mixture model approach.

## Usage

``` r
get_FP_cutoffs(dt_live, overlap_threshold = 0.05)
```

## Arguments

- dt_live:

  A `data.table` or `data.frame` containing live-cell events with
  fluorescent protein channels.

- overlap_threshold:

  Maximum allowed density overlap for Gaussian mixture-based cutoff
  estimation (passed to `find_cutoff`).

## Value

A `data.frame` with columns:

- `channel`: Channel name (factor with levels in FP order)

- `cutoff`: Numeric cutoff value

## Details

Cutoffs are estimated for the channels: `mKelly1`, `NowGFP`,
`hmKeima8.5`, `LSSmOrange`, `mTurquoise2`, and `EBFP2` using
`find_cutoff`. The returned data.frame includes the channel name and the
estimated cutoff.
