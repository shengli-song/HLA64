# Process All Binding Samples Without Exporting Plots

This function processes all binding samples in a given experiment
folder, applies batch-specific gating and fluorescence settings,
demultiplexes the fluorescence signals, and generates ridge plot objects
in memory for further use. No plots are directly exported to files.

## Usage

``` r
process_binding_samples_no_plotting(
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

  Integer. Number of columns to arrange the ridge plots (default: 12).

- plot_locus:

  Character. HLA loci to include in the plots (default: "ABQR").

## Value

A list of `ggplot` objects representing ridge plots of transformed
fluorescence values and binding assignments for all processed binding
samples.

## Details

- Loads the binding information and batch-specific settings from the
  binding folder.

- Demultiplexes each sample according to manually curated binding logic.

- Generates ridge plot objects in memory without saving to PDF.

- The function respects the order of samples in the sorted binding list
  and uses column tails to determine which plots display allele labels.

## Examples

``` r
if (FALSE) { # \dontrun{
plot_list <- process_binding_samples_no_plotting(
  experiment_folder = "path/to/experiment",
  binding_ch = "PE",
  x_title = "Anti-hIgG-PE",
  plot_cols = 12,
  plot_locus = "ABQR"
)
} # }
```
