# Process binding samples and export combined PDF plots

Processes collected binding samples using their batch-specific settings
and reviewed binding assignments, generates ridgeline plots, and exports
one or more combined PDF files.

## Usage

``` r
sort_binding_samples(binding_info_file)
```

## Arguments

- experiment_folder:

  Character scalar. Path to the experiment folder containing the
  collected binding information.

- binding_ch:

  Character scalar. Binding channel. Default is `"PE"`.

- x_title:

  Character scalar. X-axis label. Default is `"Anti-hIgG-PE"`.

- plot_cols:

  Positive integer. Maximum number of plot columns per output file.
  Default is 12.

- plot_locus:

  Character scalar containing the locus codes to display: `A`, `B`, `Q`
  for DQ, and `R` for DR. Default is `"ABQR"`.

## Value

Invisibly returns `NULL`. PDF files are written to the binding folder.

## Details

Calls
[`process_binding_samples_no_plotting()`](process_binding_samples_no_plotting.md)
and combines its plots with
[`patchwork::wrap_plots()`](https://patchwork.data-imaginist.com/reference/wrap_plots.html).
The underlying processing sorts `binding_logic` and updates
`pattern_info` in the binding-information workbook.

Files are saved in `_Binding_<binding_ch>` within the experiment folder.
Up to 40 plot rows are saved as
`_<experiment>_binding_<binding_ch>.pdf`. Larger collections are split
into files named `_<experiment>_binding_<binding_ch>_partNN_ofMM.pdf`,
each with at most 40 rows. At the default 12 columns, each file contains
at most 480 sample plots. All plot objects are generated before export.

Inspect the exported plots and, if needed, edit `binding_logic` in the
binding-information workbook and rerun this function.
