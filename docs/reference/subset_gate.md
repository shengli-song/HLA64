# Subset events using a polygon gate

Subsets flow cytometry events based on a polygon gate defined in FSC–SSC
space.

## Usage

``` r
subset_gate(x, gate_df, fsc_ch = "FSC_A", ssc_ch = "SSC_A")
```

## Arguments

- x:

  A `flowFrame`, `data.frame`, or `data.table` containing FSC and SSC
  measurements.

- gate_df:

  A `data.frame` defining a closed polygon gate with columns `x` and
  `y`.

- fsc_ch:

  Name of the FSC channel. Default is `"FSC_A"`.

- ssc_ch:

  Name of the SSC channel. Default is `"SSC_A"`.

## Value

A gated object of the same type as `x`:

- `flowFrame` if input is a `flowFrame`

- `data.table` otherwise

## Details

Events are classified as inside or outside the polygon gate using a
point-in-polygon test. The output object matches the input type.
