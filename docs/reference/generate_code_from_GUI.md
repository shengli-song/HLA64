# Generate R code from GUI Parameters

This function takes a `params` list produced by the HLA64 Shiny GUI and
generates an executable R script containing the corresponding HLA64
function call.

## Usage

``` r
generate_code_from_GUI(params)
```

## Arguments

- params:

  A named list containing all GUI-selected parameters, including:

  - `mode` — Selected processing mode (A–H).

  - `experiment_folder` — Experiment root directory.

  - `sample_folder` — Working directory for sample.

  - `ctrl_file`, `setting_file`, `name_map_file`, `channel_info_file`,
    `compensation_file`, `batch_info_file` — Input file paths.

  - Numerical parameters such as `fsc0`, `fsc1`, `coverage`, `overlap`,
    `plot_cols`, `log_interval`.

  - Character parameters such as `binding_ch`, `x_title`, `plot_locus`,
    `ctrl_type`.

  - Logical flags such as `export_binding`.

## Value

The generated R code as a character string.

## Details

The function supports multiple processing modes (A–H). Depending on the
selected mode, only the relevant parameters are exported into the
script.
