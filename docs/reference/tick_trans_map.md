# Generate Logicle-Transformed Tick Map with Labels

Creates a mapping of raw values to logicle-transformed values for
plotting axes, and attaches formatted labels for major and minor ticks.

## Usage

``` r
tick_trans_map(label_raw = c(-100, 0, 100, 1000, 10000, 1e+05))
```

## Arguments

- label_raw:

  Numeric vector of raw values to be labeled on the axis (default:
  c(-100, 0, 100, 1e3, 1e4, 1e5)).

## Value

A data.frame containing:

- raw:

  Raw numeric values.

- trans_ticks:

  Logicle-transformed values.

- labels:

  Formatted axis labels (e.g., "10^3") for major ticks; empty string for
  minor ticks.

- major_ticks:

  Numeric values corresponding to major tick positions; empty string for
  minor ticks.
