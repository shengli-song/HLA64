# Replace incorrect minus glyphs with hyphens in a PDF

This function post-processes a PDF file generated from R graphics or
other sources, replacing all instances of the '/minus' glyph name with
'/hyphen' in the PDF's internal text structure. This can resolve issues
where fonts or PDF viewers render hyphens incorrectly.

## Usage

``` r
fix_pdf_hyphens(pdf_filename)
```

## Arguments

- pdf_filename:

  Character string specifying the path to the PDF file to be corrected.
  Must point to an existing file.

## Value

Invisibly returns the path to the processed PDF file.

## Details

The function uses a system call to `sed` to perform an in-place
replacement of the glyph names. On macOS, an empty string is passed to
the `-i` flag to comply with BSD `sed` syntax. On Linux and Windows, GNU
`sed` syntax is used. Ensure that `sed` is installed and available in
your system PATH.

## Examples

``` r
if (FALSE) { # \dontrun{
fix_pdf_hyphens("figure1.pdf")
} # }
```
