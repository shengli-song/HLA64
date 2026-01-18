# Copy Example Flow Cytometry Data with Folder Structure Preserved

This function copies all example flow cytometry files included in the
HLA64 package (`inst/extdata/example_flow_data`) into a user-specified
folder, preserving the internal subfolder structure. It is useful for
testing functions or running tutorials with example datasets.

## Usage

``` r
get_example_flow_data(example_folder)
```

## Arguments

- example_folder:

  Character. Path to the folder where example data should be copied. The
  folder will be created if it does not exist.

## Value

Invisible `NULL`. Files are copied to the specified folder, keeping the
original subfolder hierarchy.
