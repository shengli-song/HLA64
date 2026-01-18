# Convert character labels to expressions for power-of-10 axis ticks

Converts a character vector like c("", "-10^2", "0", "10^3", ...) into
an expression vector suitable for `ggplot2` axis labels.

## Usage

``` r
make_power10_labels(label_vec)
```

## Arguments

- label_vec:

  Character vector of labels, possibly including "" for blanks

## Value

An expression vector usable in ggplot2
`scale_x_continuous(labels = ...)` or `scale_y_continuous(labels = ...)`

## Examples

``` r
labels <- c("", "-10^2", "0", "10^2", "10^3")
make_power10_labels(labels)
#> expression("", -10^2, 0, 10^2, 10^3)
```
