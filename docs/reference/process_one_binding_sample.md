# Process a Single Binding Sample and Generate Ridge Plot

This function processes one binding sample from a multiplexed
experiment, applies batch-specific gating and fluorescence settings,
demultiplexes the fluorescence signals, and generates a ridge plot
showing binding profiles across HLA alleles.

## Usage

``` r
process_one_binding_sample(
  combo_name,
  binding_folder,
  binding_ch,
  binding_logic,
  sample_batch,
  pattern_info,
  x_title,
  show_allele,
  plot_locus
)
```

## Arguments

- combo_name:

  Character. Combined sample name in the format "plot_title\|shortname".

- binding_folder:

  Character. Path to the folder containing binding-related files for the
  batch.

- binding_ch:

  Character. Fluorescence channel used for binding (default: "PE").

- binding_logic:

  Data frame. Manually curated binding logic for all samples in the
  batch.

- sample_batch:

  Data frame. Mapping of sample files to batches with columns `batch`
  and `binding_sample`.

- pattern_info:

  Data frame. Information about binding patterns for each sample
  including `pattern_id` and `pattern_size`.

- x_title:

  Character. Label for the x-axis in the ridge plot.

- show_allele:

  Logical. Whether to display HLA allele names on the y-axis (default:
  FALSE).

- plot_locus:

  Character. HLA loci to include in the plot (default: "ABQR").

## Value

A `ggplot` object representing the ridge plot of transformed
fluorescence values and binding assignments for the sample.

## Details

- Loads batch-specific settings from an Excel file.

- Applies compensation, transformation, and live gating on the flow
  cytometry data.

- Demultiplexes fluorescence intensities based on pre-determined
  cutoffs.

- Integrates the manually curated binding logic.

- Generates a ridge plot highlighting positive binding events.
