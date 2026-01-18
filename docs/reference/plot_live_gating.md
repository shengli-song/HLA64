# Plot FSC/SSC Live-Gating with Density Contours and Cutoff Segment

Generates a flow cytometry live-gating plot using transformed
`flowFrame` data. The function overlays sampled outlier events, 2D
density contours, and a user-defined polygon gate, with optional
visualization of an FSC-A cutoff range.

## Usage

``` r
plot_live_gating(
  ff_trans,
  fsc_cutoff_0 = 20000,
  fsc_cutoff_1 = 60000,
  gating_coords
)
```

## Arguments

- ff_trans:

  A `flowFrame` containing transformed flow cytometry data. Must include
  `FSC_A` and `SSC_A` parameters.

- fsc_cutoff_0:

  Numeric. Lower-left bound of the FSC-A cutoff region.

- fsc_cutoff_1:

  Numeric. Upper-right bound of the FSC-A cutoff region. If
  `fsc_cutoff_1 > fsc_cutoff_0`, a dashed segment is drawn.

- gating_coords:

  A data.frame or data.table containing polygon coordinates defining the
  live gate, with columns `x` and `y`.

## Value

A `ggplot` object showing FSC-A vs SSC-A live-gating structure, suitable
for saving or embedding in reports/QC summaries.

## Details

The function:

- Converts the flowFrame expression matrix to a data.table.

- Samples 20% of out-of-gate events for background display.

- Uses `ggplot2` to render outliers, 2D density contours, and the gate.

- Applies axis breaks in 50k intervals for FSC-A and SSC-A.

- Optionally draws an FSC-A low/high cutoff region.
