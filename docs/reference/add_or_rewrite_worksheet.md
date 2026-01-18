# Add or overwrite a worksheet in a workbook

This helper function checks whether a worksheet with the given name
already exists in a workbook. If it exists and `overwrite = TRUE`, the
worksheet will be removed and replaced. If it does not exist, the
worksheet is created. The provided data frame is then written to the
worksheet. Optionally, column widths can be auto-adjusted to fit the
data.

## Usage

``` r
add_or_rewrite_worksheet(
  wb,
  sheet_name,
  data_frame,
  overwrite = TRUE,
  auto_width = TRUE
)
```

## Arguments

- wb:

  A `Workbook` object created by
  [`openxlsx::createWorkbook()`](https://rdrr.io/pkg/openxlsx/man/createWorkbook.html).

- sheet_name:

  A character string specifying the name of the worksheet.

- data_frame:

  A data frame to write into the worksheet.

- overwrite:

  Logical, whether to overwrite an existing sheet with the same name
  (default = TRUE).

- auto_width:

  Logical, whether to automatically adjust column widths based on
  content (default = TRUE).

## Value

The modified workbook object (invisibly).
