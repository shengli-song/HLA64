# Derive a live-cell gate using FSC–SSC density

Computes a two-dimensional kernel density estimate (KDE) on FSC and SSC
channels to derive a contour-based live-cell gate covering a specified
fraction of events.

## Usage

``` r
gate_live(
  x,
  fsc_ch = "FSC_A",
  ssc_ch = "SSC_A",
  fsc_cutoff_0 = 20000,
  fsc_cutoff_1 = 60000,
  coverage = 0.85,
  kde_n = 200
)
```

## Arguments

- x:

  A `flowFrame`, `data.frame`, or `data.table` containing FSC and SSC
  measurements.

- fsc_ch:

  Name of the FSC channel. Default is `"FSC_A"`.

- ssc_ch:

  Name of the SSC channel. Default is `"SSC_A"`.

- fsc_cutoff_0:

  Lower FSC cutoff for optional pre-filtering.

- fsc_cutoff_1:

  Upper FSC cutoff for optional pre-filtering.

- coverage:

  Fraction of events to include within the live gate.

- kde_n:

  Number of grid points used for KDE estimation.

## Value

A `data.frame` with columns `x` and `y` defining a closed polygon
corresponding to the live-cell gate in FSC–SSC space.

## Details

Events may be optionally pre-filtered using a linear FSC–SSC boundary
prior to density estimation. A contour corresponding to the specified
coverage is extracted from the KDE and returned as a closed polygon.
