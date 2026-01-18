# Generate a Template Batch Information File for an Experiment

Creates a template Excel file (`_batch_info.xlsx`) in the specified
selected folder listing all subfolders as batches and designating
control FCS files for each batch. This file is used to guide downstream
batch processing.

## Usage

``` r
get_batch_info(selected_folder)
```

## Arguments

- selected_folder:

  Character. Path to the selected folder containing subfolders (batches)
  with FCS files.

## Value

Invisibly returns `NULL`. The main output is the `_batch_info.xlsx` file
written to the `selected_folder`.

## Details

- If a batch info file already exists, the function returns with a
  warning and does not overwrite.

- The `batch` column lists the subfolder names.

- The `ctrl_file` column lists one of the FCS files in the batch folder,
  used as a control sample.

- The `ctrl_type` column indicates whether the control is for gating
  (`"gating"`) or negative control (`"negative"`).

- The user should edit the `ctrl_file` and `ctrl_type` columns as needed
  before batch processing.

## Examples

``` r
if (FALSE) { # \dontrun{
get_batch_info("path/to/selected_folder")
} # }
```
