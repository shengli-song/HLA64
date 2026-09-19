# Import a compensation matrix into the channel information workbook

Reads a compensation matrix from a CSV file and adds or replaces the
`"Compensation"` worksheet in the supplied channel information workbook.

## Usage

``` r
incorporate_compensation(channel_info_file, compensation_file)
```

## Arguments

- channel_info_file:

  Character scalar. Path to an existing Excel workbook with a
  `"Channels"` worksheet containing a `Naming_in_data` column. This
  workbook is modified in place.

- compensation_file:

  Character scalar. Path to a compensation matrix CSV file with column
  names in the first row and row names in the first column. If the path
  is empty or does not exist, the workbook is left unchanged.

## Value

Invisibly returns `channel_info_file`.

## Details

Channel labels are read without automatic name conversion. Suffixes
beginning with `" ::"` are removed from row and column names. Names are
checked against the aliases in `Naming_in_data`, where aliases are
separated by `"|"`. An otherwise unmatched name is corrected when it has
a unique match differing by exactly one underscore-versus-slash
character. Remaining unmatched names cause an error.

Matrix entries are converted to numeric values and written without
rescaling. This function checks channel-name membership; it does not
comprehensively validate matrix dimensions or numerical suitability. An
empty or nonexistent CSV path does not remove an existing
`"Compensation"` worksheet.
