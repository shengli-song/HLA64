# Apply Logicle Transformation to Numeric Vector

Transforms raw fluorescence values using the logicle transformation and
returns a mapping of raw to transformed values.

## Usage

``` r
logicle_trans_map(raw, trans_col_name)
```

## Arguments

- raw:

  Numeric vector of raw values.

- trans_col_name:

  Character. Name of the transformed column in the returned data frame.

## Value

A data.frame with columns `raw` and the transformed values named by
`trans_col_name`.

## Examples

``` r
if (FALSE) { # \dontrun{
raw_vals <- c(0, 100, 1000, 10000, 50000)
mapping <- logicle_trans_map(raw_vals, "transformed")
} # }
```
