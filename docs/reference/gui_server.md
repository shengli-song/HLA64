# Launch HLA64 Input GUI (Server)

This function defines the server logic for the HLA64 Shiny GUI. It
handles:

- Folder and file selection using `shinyFiles`

- Dynamic UI updates based on the selected running mode

- Template file generation

- Collecting all input parameters and returning them on "Run"

## Usage

``` r
gui_server(input, output, session)
```

## Arguments

- input:

  Shiny input object

- output:

  Shiny output object

- session:

  Shiny session object

## Value

Stops the Shiny app and returns a list of parameters when the "Run"
button is clicked
