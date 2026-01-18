# Arrange ggplots with exact column alignment using egg + gtable

Arrange ggplots with exact column alignment using egg + gtable

## Usage

``` r
align_plots_exact(plot_rows, row_widths, row_heights = NULL)
```

## Arguments

- plot_rows:

  A list of rows, where each row is a list of ggplot objects

- row_widths:

  A list of numeric vectors giving widths (null units) for plots within
  each row

- row_heights:

  Numeric vector giving heights (null units) for each row

## Value

A gtable object that can be drawn with grid.draw()

## Examples

``` r
if (FALSE) { # \dontrun{
arranged <- align_plots_exact(
  plot_rows = list(
    list(p_sup, p_dummy, p_rAb),
    list(p_SAB)
  ),
  row_widths = list(
    c(16, 1, 16),
    c(33)
  ),
  row_heights = c(1, 1)
)
grid::grid.newpage()
grid::grid.draw(arranged)
} # }
```
