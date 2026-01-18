# Generate Allele Barcode Mapping

Creates a mapping of 6-bit binary barcodes to HLA alleles across four
groups (A, B, DQ, DR). Used for downstream demultiplexing of barcoded
samples.

## Usage

``` r
get_allele_map()
```

## Value

A data.table with two columns:

- barcode:

  6-bit binary string representing the barcode.

- allele:

  Corresponding HLA allele or negative control.
