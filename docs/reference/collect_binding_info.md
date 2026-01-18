# Collect Binding Information Across Batches

Aggregates binding logic, sample metadata, and plots from multiple
batches into a central folder for downstream analysis.

## Usage

``` r
collect_binding_info(experiment_folder, batch_info_file, binding_ch = "PE")
```

## Arguments

- experiment_folder:

  Character. Path to the root folder containing batch subfolders.

- batch_info_file:

  Character. Excel file containing batch metadata (columns: batch,
  ctrl_file, ctrl_type).

- binding_ch:

  Character. Name of the binding channel to collect (default `"PE"`).

## Value

Invisibly returns `NULL`. All collected information is saved in a folder
named `_Binding_<binding_ch>` within the `experiment_folder`, including:

- Batch-level binding logic (Excel sheet `binding_logic_0`),

- Sample-batch mapping (`sample_batch`),

- Batch-specific plots and settings.

## Details

- Copies `_binding_*.pdf` or `_*.pdf` plots from each batch into a
  centralized binding folder.

- Copies batch-specific settings files to the central folder.

- Merges binding logic across batches by barcode and allele columns.

- Generates an Excel file `_binding_info_<binding_ch>.xlsx` containing
  all relevant information.

- The `binding_logic_0` sheet should be manually reviewed and corrected
  before further processing.
