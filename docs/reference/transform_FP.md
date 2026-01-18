# Apply logicle transformation to fluorescent protein channels

Applies a standard logicle transformation to a predefined set of
fluorescent protein (FP) channels in a compensated `flowFrame`.

## Usage

``` r
transform_FP(ff_comp)
```

## Arguments

- ff_comp:

  A compensated `flowFrame` object.

## Value

A `flowFrame` object with logicle-transformed fluorescent protein
channels.

## Details

The transformation is applied to the channels `mKelly1`, `NowGFP`,
`hmKeima8.5`, `LSSmOrange`, `mTurquoise2`, and `EBFP2` using
[`flowCore::logicleTransform`](https://rdrr.io/pkg/flowCore/man/logicleTransform.html).
The transform parameters are fixed (t = 2^18, w = 0.5, m = 4.5, a = 0).
