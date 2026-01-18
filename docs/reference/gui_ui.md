# Launch HLA64 Input GUI (UI Only)

This function defines the user interface (UI) for the HLA64 Shiny GUI.
Users can select an experiment or sample folder, choose a running mode,
and optionally generate template files. The dynamic parameter panel
updates based on the selected mode.

## Usage

``` r
gui_ui()
```

## Value

A Shiny UI definition (fluidPage).

## Details

This function returns a Shiny UI object. To launch the full interactive
GUI, use it with `shiny::shinyApp(ui = gui_ui(), server = gui_server)`.

## Examples

``` r
if (FALSE) { # \dontrun{
shiny::shinyApp(ui = gui_ui(), server = gui_server)
} # }
```
