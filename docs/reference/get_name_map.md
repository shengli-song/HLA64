# Generate a Template Name Mapping File for Samples

Creates a template Excel file (`_name_map.xlsx`) in the specified
selected folder listing all FCS files and a placeholder column for
user-defined plot titles. This file is used to control the display
titles and order of sample plots in downstream analysis.

## Usage

``` r
get_name_map(selected_folder)
```

## Arguments

- selected_folder:

  Character. Path to the folder containing FCS files for which the name
  map template will be created.

## Value

Invisibly returns `NULL`. The main output is the `_name_map.xlsx` file
written to the `selected_folder`.

## Details

- If a name map file already exists, the function returns with a warning
  and does not overwrite.

- The `shortname` column automatically lists all FCS file names without
  the extension.

- The `plot_title` column is initialized with `"plot_title_here"` for
  the user to edit.

- The order of rows in the name map file will determine the order of
  plots in the analysis.

## Examples

``` r
if (FALSE) { # \dontrun{
get_name_map("path/to/selected_folder")
} # }
```
