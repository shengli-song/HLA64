# Generate a Template Channel Information File for an Experiment

Creates a template Excel file (`_channel_info.xlsx`) in the specified
selected folder listing all expected flow cytometry channels and their
possible alternative names. Optionally, an example FCS file can be used
to match the actual channel names in the data.

## Usage

``` r
get_channel_info(selected_folder, example_sample = "")
```

## Arguments

- selected_folder:

  Character. Path to the folder where the `_channel_info.xlsx` will be
  created.

- example_sample:

  Character. Path to an example FCS file. If provided, the function
  attempts to match the possible channel names with actual names in the
  FCS file.

## Value

Invisibly returns `NULL`. The main output is the `_channel_info.xlsx`
file written to the `selected_folder`.

## Details

- If a channel info file already exists, the function returns with a
  warning and does not overwrite.

- If `example_sample` is provided and valid, the function tries to match
  channel names from the example FCS file to the expected names.
  Unmatched channels are highlighted for manual review.

- If no `example_sample` is provided, the possible names are simply
  written to the "Naming_in_data" column.

## Examples

``` r
if (FALSE) { # \dontrun{
get_channel_info("path/to/experiment")
get_channel_info("path/to/experiment", example_sample = "path/to/sample.fcs")
} # }
```
