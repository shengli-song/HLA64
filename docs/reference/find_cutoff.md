# Estimate a cutoff separating negative and positive populations

This function fits a two-component Gaussian mixture model to the trimmed
input distribution and computes the intersection between the two normal
components as the primary cutoff. If the density at the intersection is
too high relative to the global peak (indicating strong overlap), the
function automatically falls back to a valley-finding method using
kernel density estimation.

## Usage

``` r
find_cutoff(x, trim = 0.01, overlap_threshold = 0.05)
```

## Arguments

- x:

  Numeric vector of values.

- trim:

  Fraction of values trimmed from each tail prior to model fitting.

- overlap_threshold:

  Maximum allowed density overlap at the cutoff before falling back to a
  valley-based estimate.

## Value

A numeric scalar representing the estimated cutoff.

## Details

The mixture model is fitted using expectation–maximization. If model
fitting fails or component overlap is excessive, the median of the input
data or a KDE valley between components is used instead.
