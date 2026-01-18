# Process and Export All Binding Samples as Combined PDF

This function processes all binding samples in a given experiment
folder, applies batch-specific gating and fluorescence settings,
demultiplexes the fluorescence signals, generates ridge plot objects,
and exports all plots as a single combined PDF.

## Usage

``` r
process_binding_samples(
  experiment_folder,
  binding_ch = "PE",
  x_title = "Anti-hIgG-PE",
  plot_cols = 12,
  plot_locus = "ABQR"
)
```

## Arguments

- experiment_folder:

  Character. Path to the root folder of the experiment containing batch
  subfolders.

- binding_ch:

  Character. Fluorescence channel used for binding (default: "PE").

- x_title:

  Character. Label for the x-axis in ridge plots (default:
  "Anti-hIgG-PE").

- plot_cols:

  Integer. Number of columns to arrange the ridge plots in the PDF
  (default: 12).

- plot_locus:

  Character. HLA loci to include in the plots (default: "ABQR").

## Value

Invisible `NULL`. The function saves a combined PDF of all binding plots
to the `_Binding_<channel>` folder in the experiment directory.

## Details

- Calls
  [`process_binding_samples_no_plotting()`](process_binding_samples_no_plotting.md)
  to generate the ridge plot objects in memory.

- Arranges the plots in a grid layout using
  [`egg::ggarrange`](https://rdrr.io/pkg/egg/man/ggarrange.html).

- Exports all plots to a PDF named `_binding_<channel>.pdf` inside the
  `_Binding_<channel>` folder.

- The number of rows and columns in the PDF is automatically calculated
  based on the number of samples and the specified `plot_cols`.

## Examples

``` r
if (FALSE) { # \dontrun{
process_binding_samples(
  experiment_folder = "path/to/experiment",
  binding_ch = "PE",
  x_title = "Anti-hIgG-PE",
  plot_cols = 12,
  plot_locus = "ABQR"
)
} # }
```
