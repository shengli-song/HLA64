# Launch HLA64 Interactive Input GUI

This function launches a Shiny-based GUI for the HLA64 workflow,
allowing the user to select an experiment folder, running mode, and all
related parameters interactively. After the user clicks "Run",
executable R code is generated based on the selected mode and
parameters. The code is saved to an R file (\_mmddHHMMSS_function.R) in
the experiment or sample folder. Finally, the exact code is executed and
the progress is displayed in the console.

## Usage

``` r
launch_GUI()
```

## Value

Invisibly returns a list of all selected parameters.
