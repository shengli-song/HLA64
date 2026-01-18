# Ridge Plot Visualization for HLA Reporter Cell Data

Generates a ridgeline plot for visualizing fluorescence intensity
distributions across selected HLA loci and alleles. The function
performs automatic background trimming using a two-component Gaussian
mixture model, applies a piecewise axis transformation, and supports
optional barcode and allele label display.

## Usage

``` r
ridge_plot(
  dt_plot,
  plot_title,
  x_title,
  split_x,
  left_portion = 0.15,
  show_barcode = FALSE,
  show_allele = FALSE,
  plot_locus = "ABQR"
)
```

## Arguments

- dt_plot:

  A `data.table` or `data.frame` containing columns:

  barcode

  :   Character vector of unique feature identifiers.

  transformed

  :   Numeric vector of transformed fluorescence values.

  binding

  :   Logical vector indicating binding activity (TRUE/FALSE).

  allele

  :   (Optional) HLA allele names corresponding to each barcode.

- plot_title:

  Character. Title of the plot.

- x_title:

  Character. Label for x-axis.

- split_x:

  Numeric. Position of the cut for the piecewise transformation.

- left_portion:

  Numeric. Fraction of left segment in piecewise transform (default
  0.15).

- show_barcode:

  Logical. Whether to display barcodes (default FALSE).

- show_allele:

  Logical. Whether to display allele names (default FALSE).

- plot_locus:

  Character. Locus to plot, e.g., "ABQR" (default "ABQR").

## Value

A `ggplot2` object representing the ridgeline density plot.

## Details

The function automatically identifies the negative fluorescence
population using a two-component Gaussian mixture fit via mixtools, and
determines a data-driven lower cutoff (\\\mu - 3\sigma\\) for background
trimming. The cutoff is further constrained by 0.2%–2% quantiles to
ensure robust behavior.

Each allele’s distribution is normalized by its own maximum density, and
plotted using ggridges. The x-axis is nonlinearly compressed using a
piecewise transformation to highlight both negative and positive signal
ranges.
