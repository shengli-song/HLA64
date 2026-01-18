# Apply fluorescence compensation and rename channels

Reads an FCS file, applies fluorescence compensation using the spillover
matrix stored in the file metadata, and renames channels according to a
mapping provided in a settings Excel file.

## Usage

``` r
compensation_and_renaming(fcs_file, setting_file, spill_key = "$SPILLOVER")
```

## Arguments

- fcs_file:

  Path to the input FCS file.

- setting_file:

  Excel file containing channel naming information. The sheet
  `"Channels"` must define columns `Naming_in_data` and `Channel`.

- spill_key:

  Keyword name used to retrieve the spillover matrix from the FCS file
  metadata.

## Value

A compensated `flowFrame` with updated channel names.

## Details

Channel renaming is performed by exact matching of channel names in the
FCS file to entries in the `Naming_in_data` column of the settings file.
Channels without a unique match are left unchanged.
