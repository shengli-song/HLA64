# Sort Binding Samples by Pattern

Reorders samples in a binding logic worksheet based on their binding
patterns, and generates a summary of unique patterns and their sizes.

## Usage

``` r
sort_binding_samples(binding_info_file)
```

## Arguments

- binding_info_file:

  Character. Path to the Excel file containing the binding information.
  The file must contain a worksheet named `"binding_logic"` that has
  been manually reviewed and corrected.

## Value

A character vector of sample names sorted by descending pattern
similarity. The input Excel file is updated with:

- `"binding_logic"` sheet: samples reordered according to pattern.

- `"pattern_info"` sheet: summary of unique patterns, pattern IDs, and
  the number of samples per pattern.

## Details

- Samples are ordered so that those sharing similar binding patterns are
  grouped together.

- The function uses `dplyr` and `tidyr` to summarize and pivot pattern
  information.

- It overwrites the existing worksheets in the provided Excel file.

## Examples

``` r
if (FALSE) { # \dontrun{
ordered_samples <- sort_binding_samples("path/to/_binding_info_PE.xlsx")
} # }
```
