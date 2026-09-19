# Apply fluorescence compensation and rename FCS channels

Reads an FCS file, applies a custom matrix from the settings workbook or
the spillover matrix embedded in the FCS file, and renames channels
according to the workbook's channel mappings.

## Usage

``` r
compensation_and_renaming(fcs_file, setting_file)
```

## Arguments

- fcs_file:

  Character scalar. Path to the input FCS file.

- setting_file:

  Character scalar. Path to an Excel workbook with a `"Channels"`
  worksheet containing `Naming_in_data` and `Channel` columns. An
  optional `"Compensation"` worksheet contains the custom matrix, with
  column names in the first row and row names in the first column.

## Value

A compensated `flowFrame` with updated channel names.

## Details

Exactly one FCS keyword name must contain uppercase `"SPILL"`. Zero or
multiple matches cause an error, including when a custom matrix is
available, because its channels are compared with those of the embedded
spillover matrix.

If the compensation worksheet cannot be read, the embedded matrix is
used. If the custom matrix's column-name set differs from the FCS
spillover channel set, a warning is issued and the embedded matrix is
used. Otherwise, the custom matrix is reordered by the FCS spillover
channel names and passed to compensation. Supply a numeric square matrix
with matching, unique row and column names. Other malformed matrices may
raise errors rather than fall back to the embedded matrix.

Renaming is performed after compensation using anchored regular
expressions constructed from `Naming_in_data`; `"|"` can separate
alternative channel names. A channel is renamed only when exactly one
mapping row matches. Otherwise, its original name is kept.
