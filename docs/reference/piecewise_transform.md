# Custom Piecewise Linear Transformation for Visualization

Defines a two-segment linear transformation that compresses or expands
portions of an axis range, typically for better visualization of
populations spanning wide dynamic ranges (e.g., negative and positive
fluorescence signals).

## Usage

``` r
piecewise_transform(cut1 = 1.3, w1 = 0.15, min_val = -2, max_val = 4.5)
```

## Arguments

- cut1:

  Numeric. Breakpoint separating the lower and upper segments. Default
  is 1.3.

- w1:

  Numeric. Proportion of the transformed scale assigned to the lower
  segment (between `min_val` and `cut1`). Default is 0.15.

- min_val:

  Numeric. Minimum value of the input domain. Default is -2.

- max_val:

  Numeric. Maximum value of the input domain. Default is 4.5.

## Value

A transformation object created by
[`scales::trans_new()`](https://scales.r-lib.org/reference/new_transform.html),
suitable for use in ggplot2 scale functions such as:
`scale_x_continuous(trans = piecewise_transform())`.

## Details

The transformation maps the input domain `[min_val, max_val]` onto
`[0, 1]` in two linear segments:

- Segment 1: `min_val → cut1` mapped to `0 → w1`

- Segment 2: `cut1 → max_val` mapped to `w1 → 1`

This provides smooth compression around the breakpoint, preserving
proportionality within each region.

## Examples

``` r
if (FALSE) { # \dontrun{
ggplot(df, aes(x = signal, y = density)) +
  geom_line() +
  scale_x_continuous(trans = piecewise_transform(cut1 = 1.3, w1 = 0.2))
} # }
```
