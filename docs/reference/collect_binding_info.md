# Collect binding information across batches

Collects binding logic, batch metadata, FCS files, settings, and plots
in a central folder for review and subsequent binding-summary plots.

## Usage

``` r
collect_binding_info(experiment_folder, batch_info_file, binding_ch = "PE")
```

## Arguments

- experiment_folder:

  Character scalar. Path to the experiment folder containing batch
  subfolders.

- batch_info_file:

  Character scalar. Path to the batch metadata workbook, with columns
  `batch`, `ctrl_file`, and `ctrl_type`.

- binding_ch:

  Character scalar. Binding channel. Default is `"PE"`.

## Value

Invisibly returns `NULL`. Collected files are written to the binding
folder.

## Details

Outputs are collected in `_Binding_<binding_ch>` within the experiment
folder. The workbook is named
`_<experiment>_binding_info_<binding_ch>.xlsx`, where `<experiment>` is
the experiment folder's basename.

The workbook contains `batch_info`, `sample_batch`, `binding_logic_0`,
and `binding_logic` worksheets. The two logic worksheets initially
contain the same data. Retain `binding_logic_0` as the original copy and
review or correct `binding_logic` for downstream processing. Rerunning
this function overwrites the workbook, including any manual corrections.
