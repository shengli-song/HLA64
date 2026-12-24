
#' Launch HLA64 Input GUI (UI Only)
#'
#' This function defines the user interface (UI) for the HLA64 Shiny GUI.
#' Users can select an experiment or sample folder, choose a running mode,
#' and optionally generate template files. The dynamic parameter panel
#' updates based on the selected mode.
#'
#' This function returns a Shiny UI object. To launch the full interactive
#' GUI, use it with `shiny::shinyApp(ui = gui_ui(), server = gui_server)`.
#'
#' @return A Shiny UI definition (fluidPage).
#' @examples
#' \dontrun{
#' shiny::shinyApp(ui = gui_ui(), server = gui_server)
#' }
#' @export
gui_ui <- function()
{
  shiny::fluidPage(

    # Add CSS so the dropdown opens tall enough to show all items
    shiny::tags$head(
      shiny::tags$style(
        shiny::HTML(".selectize-dropdown .selectize-dropdown-content {max-height: none !important;}")
      )
    ),

    shiny::titlePanel("HLA64 Input GUI"),

    shiny::fluidRow(
      shiny::column(width = 4,
                    shiny::h3("Select Experiment / Sample Folder"),
                    shinyFiles::shinyDirButton("exp_folder", "Choose folder", "Select experiment folder"),
                    shiny::verbatimTextOutput("exp_folder_path"),

                    shiny::h3("Select Mode"),
                    shiny::selectInput(
                      "mode", "Running mode:",
                      choices = c(
                        "Choose a mode" = "",
                        "A. Process Control",
                        "B. Process Samples",
                        "C. Process Samples against Control",
                        "D. Process One Batch",
                        "E. Process Batches",
                        "F. Parallelized Process Multi-Batches",
                        "G. Summarize: Collect Binding Info",
                        "H. Summarize: Process Binding Samples"
                      ),
                      selected = ""
                    ),

                    shiny::uiOutput("template_panel")
      ),

      shiny::column(
        width = 8,
        style = "border-left: 2px solid #cccccc; padding-left: 15px;",
        shiny::uiOutput("param_panel")
      )
    )
  )
}





#' Launch HLA64 Input GUI (Server)
#'
#' This function defines the server logic for the HLA64 Shiny GUI. It handles:
#' - Folder and file selection using `shinyFiles`
#' - Dynamic UI updates based on the selected running mode
#' - Template file generation
#' - Collecting all input parameters and returning them on "Run"
#'
#' @param input Shiny input object
#' @param output Shiny output object
#' @param session Shiny session object
#' @return Stops the Shiny app and returns a list of parameters when the "Run" button is clicked
#' @export
gui_server <- function(input, output, session) {

  # --------------------------
  # Helper: Detect drives (cross-platform)
  # --------------------------
  get_volumes <- function() {
    sysname <- Sys.info()[["sysname"]]

    if (sysname == "Windows") {
      # Detect accessible drive letters without using wmic
      vols <- paste0(LETTERS, ":/")
      vols <- vols[dir.exists(vols)]

      stats::setNames(vols, sub("/$", "", vols))

    } else if (sysname %in% c("Linux", "Darwin")) {
      c(Root = "/", Home = Sys.getenv("HOME"))

    } else {
      c(Home = Sys.getenv("HOME"))
    }
  }

  base_roots <- get_volumes()

  # --------------------------
  # Folder selection
  # --------------------------
  shinyFiles::shinyDirChoose(input, "exp_folder", roots = base_roots)

  exp_dir <- shiny::reactive({
    shiny::req(input$exp_folder)
    folder <- shinyFiles::parseDirPath(base_roots, input$exp_folder)
    if (length(folder) == 0 || !nzchar(folder) || !dir.exists(folder)) return(NULL)
    folder
  })

  output$exp_folder_path <- shiny::renderPrint({ shiny::req(exp_dir()); exp_dir() })

  get_selected_path <- function(roots, selection) {
    if (is.null(selection)) return(NULL)
    df <- shinyFiles::parseFilePaths(roots, selection)
    if (nrow(df) == 0) return(NULL)
    unname(df$datapath[1])
  }

  roots_reactive <- shiny::reactive({
    if (!is.null(exp_dir())) c(Experiment = exp_dir()) else base_roots
  })


  # --------------------------
  # Dynamic template UI
  # --------------------------
  output$template_panel <- shiny::renderUI({
    shiny::req(exp_dir(), input$mode)
    btn <- function(id, label) shiny::actionButton(id, label, class = "btn-secondary")

    shiny::tagList(
      shiny::hr(style = "border-top: 2px solid #cccccc; margin-top:30px; margin-bottom:10px;"),
      shiny::h3("Optional: Get Template Files"),

      switch(input$mode,
           "A. Process Control" = shiny::tagList(
             shinyFiles::shinyFilesButton("example_file", "Optional: Choose example_file", "Select example file", multiple = FALSE),
             shiny::verbatimTextOutput("example_file_path"),
             shiny::tags$div(style = "margin-top: 15px;"),
             btn("btn_channel_info", "Get channel_info template")
           ),
           "B. Process Samples" = shiny::tagList(btn("btn_name_map", "Get name_map template")),
           "C. Process Samples against Control" = shiny::tagList(
             shinyFiles::shinyFilesButton("example_file", "Optional: Choose example_file", "Select example file", multiple = FALSE),
             shiny::verbatimTextOutput("example_file_path"),
             shiny::tags$div(style = "margin-top: 15px;"),
             btn("btn_channel_info", "Get channel_info template"),
             btn("btn_name_map", "Get name_map template")
           ),
           "D. Process One Batch" = shiny::tagList(
             shinyFiles::shinyFilesButton("example_file", "Optional: Choose example_file", "Select example file", multiple = FALSE),
             shiny::verbatimTextOutput("example_file_path"),
             shiny::tags$div(style = "margin-top: 15px;"),
             btn("btn_channel_info", "Get channel_info template"),
             btn("btn_name_map", "Get name_map template")
           ),
           "E. Process Batches" = shiny::tagList(
             shinyFiles::shinyFilesButton("example_file", "Optional: Choose example_file", "Select example file", multiple = FALSE),
             shiny::verbatimTextOutput("example_file_path"),
             shiny::tags$div(style = "margin-top: 15px;"),
             btn("btn_channel_info", "Get channel_info template"),
             btn("btn_batch_info", "Get batch_info template")
           ),
           "F. Parallelized Process Multi-Batches" = shiny::tagList(
             shinyFiles::shinyFilesButton("example_file", "Optional: Choose example_file", "Select example file", multiple = FALSE),
             shiny::verbatimTextOutput("example_file_path"),
             shiny::tags$div(style = "margin-top: 15px;"),
             btn("btn_channel_info", "Get channel_info template"),
             btn("btn_batch_info", "Get batch_info template")
           ),
           "G. Summarize: Collect Binding Info" = shiny::tagList(btn("btn_batch_info", "Get batch_info template")),
           "H. Summarize: Process Binding Samples" = shiny::tagList(),
           shiny::tagList()
      )
    )
  })

  # --------------------------
  # Reactive values for all file inputs
  # --------------------------
  example_file <- shiny::reactiveVal("")
  ctrl_file <- shiny::reactiveVal("")
  setting_file <- shiny::reactiveVal("")
  name_map_file <- shiny::reactiveVal("")
  channel_info_file <- shiny::reactiveVal("")
  compensation_file <- shiny::reactiveVal("")
  batch_info_file <- shiny::reactiveVal("")

  # Initialize shinyFileChoose for each input
  shinyFiles::shinyFileChoose(input, "example_file", roots = roots_reactive, filetypes = c("fcs"))
  shinyFiles::shinyFileChoose(input, "ctrl_file", roots = roots_reactive, filetypes = c("fcs"))
  shinyFiles::shinyFileChoose(input, "setting_file", roots = roots_reactive, filetypes = c("xlsx"))
  shinyFiles::shinyFileChoose(input, "name_map_file", roots = roots_reactive, filetypes = c("xlsx"))
  shinyFiles::shinyFileChoose(input, "channel_info_file", roots = roots_reactive, filetypes = c("xlsx"))
  shinyFiles::shinyFileChoose(input, "compensation_file", roots = roots_reactive, filetypes = c("csv"))
  shinyFiles::shinyFileChoose(input, "batch_info_file", roots = roots_reactive, filetypes = c("xlsx"))

  # Generic observeEvent for updating reactiveVals
  update_file_reactive <- function(input_id, reactive_val) {
    shiny::observeEvent(input[[input_id]], {
      file <- get_selected_path(roots_reactive(), input[[input_id]])
      # Always normalize: valid path OR ""
      reactive_val(if (!is.null(file) && nzchar(file)) file else "")
    })
  }

  update_file_reactive("example_file", example_file)
  update_file_reactive("ctrl_file", ctrl_file)
  update_file_reactive("setting_file", setting_file)
  update_file_reactive("name_map_file", name_map_file)
  update_file_reactive("channel_info_file", channel_info_file)
  update_file_reactive("compensation_file", compensation_file)
  update_file_reactive("batch_info_file", batch_info_file)

  # Render text outputs for all file inputs
  render_file_text <- function(reactive_val, default_msg) {
    shiny::renderText({
      if (reactive_val() == "") default_msg else reactive_val()
    })
  }

  output$example_file_path <- render_file_text(example_file, "Optional: example FCS file used to set up channel names")
  output$ctrl_file_path <- render_file_text(ctrl_file, "Control FCS file used to define live gating, FP cutoff, and negative MFI")
  output$setting_file_path <- render_file_text(setting_file, "Excel file containing settings derived from the control FCS file")
  output$name_map_file_path <- render_file_text(name_map_file, "Optional: custom plot titles corresponding to individual FCS files")
  output$channel_info_file_path <- render_file_text(channel_info_file, "Standard fluorescence channel naming definitions")
  output$compensation_file_path <- render_file_text(compensation_file, "Optional: compensation matrix exported from FlowJo")
  output$batch_info_file_path <- render_file_text(batch_info_file, "Batch information for multi-batch experiments")


  # --------------------------
  # Template buttons
  # --------------------------

  template_msg <- shiny::reactiveVal(character())

  append_msg <- function(msg) {
    template_msg(c(template_msg(), msg))
  }

  shiny::observeEvent(input$btn_channel_info, {
    shiny::showModal(
      shiny::modalDialog(
        title = "Generating channel_info template",
        "File will be created in the experiment/sample folder.",
        easyClose = TRUE
      )
    )

    get_channel_info(exp_dir(), example_file())

    append_msg(paste0("selected_folder <- ", shQuote(exp_dir()), "\n"))
    append_msg(paste0("example_sample <- ", shQuote(example_file()), "\n"))
    append_msg("HLA64::get_channel_info(selected_folder, example_sample)\n\n")
  })


  shiny::observeEvent(input$btn_name_map, {
    shiny::showModal(
      shiny::modalDialog(
        title="Generating name_map template",
        "File will be created in the experiment/sample folder.",
        easyClose=TRUE))

    get_name_map(exp_dir())

    append_msg(paste0("selected_folder <- ", shQuote(exp_dir()), "\n"))
    append_msg("HLA64::get_name_map(selected_folder)\n\n")
  })

  shiny::observeEvent(input$btn_batch_info, {
    shiny::showModal(
      shiny::modalDialog(
        title="Generating batch_info template",
        "File will be created in the experiment/sample folder.",
        easyClose=TRUE))

    get_batch_info(exp_dir())

    append_msg(paste0("selected_folder <- ", shQuote(exp_dir()), "\n"))
    append_msg("HLA64::get_batch_info(selected_folder)\n\n")
  })


  # --------------------------
  # UI Blocks
  # --------------------------

  ui_block_ctrl_file <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Control file:")),
      shiny::column(3, shinyFiles::shinyFilesButton("ctrl_file", "Choose ctrl_file", "Select control file", multiple = FALSE)),
      shiny::column(7, shiny::verbatimTextOutput("ctrl_file_path", placeholder = TRUE))
    )
  )

  ui_block_setting_file <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Setting file:")),
      shiny::column(3, shinyFiles::shinyFilesButton("setting_file", "Choose setting_file", "Select setting file", multiple = FALSE)),
      shiny::column(7, shiny::verbatimTextOutput("setting_file_path", placeholder = TRUE))
    )
  )

  ui_block_batch_info_file <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Batch info file:")),
      shiny::column(3, shinyFiles::shinyFilesButton("batch_info_file", "Choose batch_info_file", "Select batch info file", multiple = FALSE)),
      shiny::column(7, shiny::verbatimTextOutput("batch_info_file_path", placeholder = TRUE))
    )
  )

  ui_block_channel_info_file <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Channel info file:")),
      shiny::column(3, shinyFiles::shinyFilesButton("channel_info_file","Choose channel_info_file","Select channel info file",multiple=FALSE)),
      shiny::column(7, shiny::verbatimTextOutput("channel_info_file_path", placeholder = TRUE))
    )
  )

  ui_block_compensation_file <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Compensation file:")),
      shiny::column(3, shinyFiles::shinyFilesButton("compensation_file","Choose compensation_file","Select compensation file",multiple=FALSE)),
      shiny::column(7, shiny::verbatimTextOutput("compensation_file_path", placeholder = TRUE))
    )
  )

  ui_block_name_map_file <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Optional: name map file:")),
      shiny::column(3, shinyFiles::shinyFilesButton("name_map_file", "Choose name_map_file", "Select name map file", multiple = FALSE)),
      shiny::column(7, shiny::verbatimTextOutput("name_map_file_path", placeholder = TRUE))
    )
  )

  ui_block_binding_ch <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Binding channel:")),
      shiny::column(3, shiny::selectInput("binding_ch", NULL, choices = c("PE","AF647"), selected = "PE")),
      shiny::column(7, shiny::tags$span("Fluorescence channel used to detect antibody binding (PE or AF647)"))
    )
  )

  ui_block_fsc0 <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("FSC cutoff 0:")),
      shiny::column(3, shiny::numericInput("fsc0", NULL, value = 20000)),
      shiny::column(7, shiny::tags$span("Lower-left FSC cutoff to exclude debris and dead cells"))
    )
  )

  ui_block_fsc1 <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("FSC cutoff 1:")),
      shiny::column(3, shiny::numericInput("fsc1", NULL, value = 60000)),
      shiny::column(7, shiny::tags$span("Upper-right FSC cutoff to exclude debris and dead cells"))
    )
  )

  ui_block_coverage <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Coverage:")),
      shiny::column(3, shiny::numericInput("coverage", NULL, value = 0.85, min = 0, max = 1, step = 0.01)),
      shiny::column(7, shiny::tags$span("Fraction of the total cell population to include in the live gate"))
    )
  )

  ui_block_overlap <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Overlap threshold:")),
      shiny::column(3, shiny::numericInput("overlap", NULL, value = 0.05, min = 0, max = 1, step = 0.01)),
      shiny::column(7, shiny::tags$span("Ratio of density at cutoff to peak density above which the FP cutoff is set at the density valley"))
    )
  )

  ui_block_plot_cols <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Plot columns:")),
      shiny::column(3, shiny::numericInput("plot_cols", NULL, value = 12, min = 1)),
      shiny::column(7, shiny::tags$span("Number of columns to use when arranging plots for PDF export"))
    )
  )

  ui_block_export_binding <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Export binding:")),
      shiny::column(3, shiny::checkboxInput("export_binding", NULL, value = TRUE)),
      shiny::column(7, shiny::tags$span("Whether to export separate binding-only plots"))
    )
  )

  ui_block_export_gating <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Export gating:")),
      shiny::column(3, shiny::checkboxInput("export_gating", NULL, value = TRUE)),
      shiny::column(7, shiny::tags$span("Whether to export live- and FP-gating plots (time-consuming)"))
    )
  )

  ui_block_x_title <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("X-axis title:")),
      shiny::column(3, shiny::textInput("x_title", NULL, value = "Anti-hIgG-PE")),
      shiny::column(7, shiny::tags$span("Text specifying the x-axis title for plots"))
    )
  )

  ui_block_plot_locus <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Plot locus:")),
      shiny::column(3, shiny::selectInput("plot_locus", NULL, choices = c("A","B","Q","R","AB","QR","ABQR"), selected = "ABQR")),
      shiny::column(7, shiny::tags$span("Text specifying which HLA loci to include in the plots"))
    )
  )

  ui_block_ctrl_type <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Control type:")),
      shiny::column(3, shiny::selectInput("ctrl_type", NULL, choices = c("gating","negative"))),
      shiny::column(7, shiny::tags$span("Control sample purpose: live-gating/FP cutoff only or also negative-MFI"))
    )
  )

  ui_block_log_interval <- shiny::tags$div(
    style = "margin-bottom:5px;",
    shiny::fluidRow(
      shiny::column(2, shiny::tags$label("Log interval (sec):")),
      shiny::column(3, shiny::numericInput("log_interval", NULL, value = 3, min = 1)),
      shiny::column(7, shiny::tags$span("Time interval (seconds) for updating the progress log"))
    )
  )


  # --------------------------
  # Dynamic parameter UI
  # --------------------------

  output$param_panel <- shiny::renderUI({
    shiny::req(exp_dir(), input$mode)

    shiny::tagList(
      switch(input$mode,

             "A. Process Control" = shiny::tagList(
               ui_block_ctrl_file,
               ui_block_channel_info_file,
               ui_block_compensation_file,
               ui_block_binding_ch,
               ui_block_fsc0,
               ui_block_fsc1,
               ui_block_coverage,
               ui_block_overlap
             ),

             "B. Process Samples" = shiny::tagList(
               ui_block_setting_file,
               ui_block_name_map_file,
               ui_block_binding_ch,
               ui_block_plot_cols,
               ui_block_export_binding,
               ui_block_export_gating,
               ui_block_x_title,
               ui_block_plot_locus
             ),

             "C. Process Samples against Control" = shiny::tagList(
               ui_block_ctrl_file,
               ui_block_channel_info_file,
               ui_block_compensation_file,
               ui_block_name_map_file,
               ui_block_binding_ch,
               ui_block_fsc0,
               ui_block_fsc1,
               ui_block_coverage,
               ui_block_overlap,
               ui_block_plot_cols,
               ui_block_export_binding,
               ui_block_export_gating,
               ui_block_x_title,
               ui_block_plot_locus
             ),

             "D. Process One Batch" = shiny::tagList(
               ui_block_ctrl_file,
               ui_block_ctrl_type,
               ui_block_channel_info_file,
               ui_block_compensation_file,
               ui_block_name_map_file,
               ui_block_binding_ch,
               ui_block_fsc0,
               ui_block_fsc1,
               ui_block_coverage,
               ui_block_overlap,
               ui_block_plot_cols,
               ui_block_export_binding,
               ui_block_export_gating,
               ui_block_x_title,
               ui_block_plot_locus
             ),

             "E. Process Batches" = shiny::tagList(
               ui_block_batch_info_file,
               ui_block_channel_info_file,
               ui_block_compensation_file,
               ui_block_binding_ch,
               ui_block_fsc0,
               ui_block_fsc1,
               ui_block_coverage,
               ui_block_overlap,
               ui_block_plot_cols,
               ui_block_export_binding,
               ui_block_export_gating,
               ui_block_x_title,
               ui_block_plot_locus
             ),

             "F. Parallelized Process Multi-Batches" = shiny::tagList(
               ui_block_batch_info_file,
               ui_block_channel_info_file,
               ui_block_compensation_file,
               ui_block_binding_ch,
               ui_block_fsc0,
               ui_block_fsc1,
               ui_block_coverage,
               ui_block_overlap,
               ui_block_plot_cols,
               ui_block_export_binding,
               ui_block_export_gating,
               ui_block_x_title,
               ui_block_plot_locus,
               ui_block_log_interval
             ),

             "G. Summarize: Collect Binding Info" = shiny::tagList(
               ui_block_batch_info_file,
               ui_block_binding_ch
             ),

             "H. Summarize: Process Binding Samples" = shiny::tagList(
               ui_block_binding_ch,
               ui_block_x_title,
               ui_block_plot_cols,
               ui_block_plot_locus
             )
      ),

      shiny::hr(style = "border-top: 2px solid #cccccc; margin-top:10px; margin-bottom:20px;"),

      shiny::fluidRow(
        # Run button on the left
        shiny::column(
          width = 1,
          shiny::div(
            style = "margin-bottom:10px;",
            shiny::actionButton("run", "Run", class = "btn-primary")
          )
        ),

        # Message on the right
        shiny::column(
          width = 11,
          shiny::div(
            style = "margin-bottom:5px;",
            shiny::tags$label(
              shiny::HTML(
                "Click 'Run' to generate the code and execute in the R console.<br>
                 After clicking, the app will close automatically."
              )
            )
          )
        )
      )
    )
  })


  # --------------------------
  # Run button: collect all parameters and exit
  # --------------------------

  shiny::observeEvent(input$run, {

    params <- list(
      mode = input$mode,
      experiment_folder = exp_dir(),
      sample_folder = exp_dir(),
      template_code = paste(template_msg(), collapse = ""),

      ctrl_file = ctrl_file(),
      setting_file = setting_file(),
      name_map_file = name_map_file(),
      channel_info_file = channel_info_file(),
      compensation_file = compensation_file(),
      batch_info_file = batch_info_file(),
      binding_ch = input$binding_ch,
      fsc0 = input$fsc0,
      fsc1 = input$fsc1,
      coverage = input$coverage,
      overlap = input$overlap,
      plot_cols = input$plot_cols,
      export_binding = input$export_binding,
      export_gating = input$export_gating,
      x_title = input$x_title,
      plot_locus = input$plot_locus,
      ctrl_type = input$ctrl_type,
      log_interval = input$log_interval
    )

    # --- Insert a popup message ---
    shiny::insertUI(
      selector = "body",
      ui = shiny::tags$div(
        style = "
        position: fixed;
        top: 30%;
        left: 50%;
        transform: translate(-50%, -50%);
        background-color: #fffa65; /* bright yellow */
        color: black;
        padding: 20px 30px;
        border-radius: 8px;
        font-size: 18px;
        font-weight: bold;
        text-align: center;
        box-shadow: 0px 4px 10px rgba(0,0,0,0.3);
        z-index: 9999;
      ",
        "The code has been generated, saved in the experiment/sample folder,
       and is now being executed in the R console.
       It is safe to close this browser tab."
      )
    )

    shiny::stopApp(params)
  })
}



#' Generate R code from GUI Parameters
#'
#' This function takes a \code{params} list produced by the HLA64 Shiny GUI
#' and generates an executable R script containing the corresponding
#' HLA64 function call.
#'
#' The function supports multiple processing modes (A–H). Depending on the
#' selected mode, only the relevant parameters are exported into the script.
#'
#' @param params A named list containing all GUI-selected parameters, including:
#'   \itemize{
#'     \item \code{mode} — Selected processing mode (A–H).
#'     \item \code{experiment_folder} — Experiment root directory.
#'     \item \code{sample_folder} — Working directory for sample.
#'     \item \code{ctrl_file}, \code{setting_file}, \code{name_map_file},
#'           \code{channel_info_file}, \code{compensation_file},
#'           \code{batch_info_file} — Input file paths.
#'     \item Numerical parameters such as \code{fsc0}, \code{fsc1},
#'           \code{coverage}, \code{overlap}, \code{plot_cols},
#'           \code{log_interval}.
#'     \item Character parameters such as \code{binding_ch}, \code{x_title},
#'           \code{plot_locus}, \code{ctrl_type}.
#'     \item Logical flags such as \code{export_binding}.
#'   }
#'
#' @return The generated R code as a character string.
#'
#' @export
generate_code_from_GUI <- function(params)
{
  template_code <- params$template_code

  par_experiment_folder <- sprintf('  experiment_folder = "%s"', params$experiment_folder)
  par_sample_folder <- sprintf('  sample_folder = "%s"', params$sample_folder)
  par_ctrl_file <- sprintf('  ctrl_file = "%s"', params$ctrl_file)
  par_setting_file <- sprintf('  setting_file = "%s"', params$setting_file)
  par_name_map_file <- sprintf('  name_map_file = "%s"', params$name_map_file)
  par_channel_info_file <- sprintf('  channel_info_file = "%s"', params$channel_info_file)
  par_compensation_file <- sprintf('  compensation_file = "%s"', params$compensation_file)
  par_batch_info_file <- sprintf('  batch_info_file = "%s"', params$batch_info_file)
  par_binding_ch <- sprintf('  binding_ch = "%s"', params$binding_ch)

  par_fsc_cutoff_0 <- sprintf('  fsc_cutoff_0 = %d', params$fsc0)
  par_fsc_cutoff_1 <- sprintf('  fsc_cutoff_1 = %d', params$fsc1)
  par_coverage <- sprintf('  coverage = %.2f', params$coverage)
  par_overlap_threshold <- sprintf('  overlap_threshold = %.2f', params$overlap)
  par_plot_cols <- sprintf('  plot_cols = %d', params$plot_cols)

  par_export_binding <- sprintf('  export_binding = %s', params$export_binding)
  par_export_gating <- sprintf('  export_gating = %s', params$export_gating)

  par_x_title <- sprintf('  x_title = "%s"', params$x_title)
  par_plot_locus <- sprintf('  plot_locus = "%s"', params$plot_locus)
  par_ctrl_type <- sprintf('  ctrl_type = "%s"', params$ctrl_type)

  par_log_interval <- sprintf('  log_interval = %d', params$log_interval)


  if (params$mode == "A. Process Control") {

    par <- paste(
      par_sample_folder,
      par_ctrl_file,
      par_channel_info_file,
      par_compensation_file,
      par_binding_ch,
      par_fsc_cutoff_0,
      par_fsc_cutoff_1,
      par_coverage,
      par_overlap_threshold,
      sep = ",\n"
    )

    function_line <- "HLA64::process_ctrl(\n"
  }

  if (params$mode == "B. Process Samples") {

    par <- paste(
      par_sample_folder,
      par_setting_file,
      par_name_map_file,
      par_binding_ch,
      par_plot_cols,
      par_export_binding,
      par_export_gating,
      par_x_title,
      par_plot_locus,
      "  log_file = NULL",
      sep = ",\n"
    )

    function_line <- "HLA64::process_samples(\n"
  }

  if (params$mode == "C. Process Samples against Control") {

    par <- paste(
      par_ctrl_file,
      par_sample_folder,
      par_channel_info_file,
      par_compensation_file,
      par_name_map_file,
      par_binding_ch,
      par_fsc_cutoff_0,
      par_fsc_cutoff_1,
      par_coverage,
      par_overlap_threshold,
      par_plot_cols,
      par_export_binding,
      par_export_gating,
      par_x_title,
      par_plot_locus,
      sep = ",\n"
    )

    function_line <- "HLA64::process_samples_against_ctrl(\n"
  }

  if (params$mode == "D. Process One Batch") {

    par <- paste(
      par_sample_folder,
      par_ctrl_file,
      par_ctrl_type,
      par_channel_info_file,
      par_compensation_file,
      par_name_map_file,
      par_binding_ch,
      par_fsc_cutoff_0,
      par_fsc_cutoff_1,
      par_coverage,
      par_overlap_threshold,
      par_plot_cols,
      par_export_binding,
      par_export_gating,
      par_x_title,
      par_plot_locus,
      sep = ",\n"
    )

    function_line <- "HLA64::process_one_batch(\n"
  }

  if (params$mode == "E. Process Batches") {

    template_code <- gsub("sample_folder", "experiment_folder", template_code, fixed = TRUE)

    par <- paste(
      par_experiment_folder,
      par_batch_info_file,
      par_channel_info_file,
      par_compensation_file,
      par_binding_ch,
      par_fsc_cutoff_0,
      par_fsc_cutoff_1,
      par_coverage,
      par_overlap_threshold,
      par_plot_cols,
      par_export_binding,
      par_export_gating,
      par_x_title,
      par_plot_locus,
      sep = ",\n"
    )

    function_line <- "HLA64::process_batches(\n"
  }

  if (params$mode == "F. Parallelized Process Multi-Batches") {

    template_code <- gsub("sample_folder", "experiment_folder", template_code, fixed = TRUE)

    par <- paste(
      par_experiment_folder,
      par_batch_info_file,
      par_channel_info_file,
      par_compensation_file,
      par_binding_ch,
      par_fsc_cutoff_0,
      par_fsc_cutoff_1,
      par_coverage,
      par_overlap_threshold,
      par_plot_cols,
      par_export_binding,
      par_export_gating,
      par_x_title,
      par_plot_locus,
      par_log_interval,
      sep = ",\n"
    )

    function_line <- "HLA64::process_batches_parallel(\n"
  }

  if (params$mode == "G. Summarize: Collect Binding Info") {

    template_code <- gsub("sample_folder", "experiment_folder", template_code, fixed = TRUE)

    par <- paste(
      par_experiment_folder,
      par_batch_info_file,
      par_binding_ch,
      sep = ",\n"
    )

    function_line <- "HLA64::collect_binding_info(\n"
  }

  if (params$mode == "H. Summarize: Process Binding Samples") {

    template_code <- gsub("sample_folder", "experiment_folder", template_code, fixed = TRUE)

    par <- paste(
      par_experiment_folder,
      par_binding_ch,
      par_x_title,
      par_plot_cols,
      par_plot_locus,
      sep = ",\n"
    )

    function_line <- "HLA64::process_binding_samples(\n"
  }

  ## ---- combine and return the code ----

  template_code <- paste0("\n", template_code)

  run_code <- paste0(function_line, par, "\n)")

  return(list(template_code = template_code, run_code = run_code))

}


#' Launch HLA64 Interactive Input GUI
#'
#' This function launches a Shiny-based GUI for the HLA64 workflow, allowing
#' the user to select an experiment folder, running mode, and all related
#' parameters interactively. After the user clicks "Run", executable R code is
#' generated based on the selected mode and parameters. The code is saved to an R
#' file (_mmddHHMMSS_function.R) in the experiment or sample folder. Finally, the exact
#' code is executed and the progress is displayed in the console.
#'
#' @return Invisibly returns a list of all selected parameters.
#' @export
launch_GUI <- function()
{
  # Launch Shiny App
  app <- shiny::shinyApp(ui = gui_ui(), server = gui_server)
  params <- shiny::runApp(app, launch.browser = TRUE)

  # -------------------------------
  # Generate and document (for record purposes) the R code from GUI
  # -------------------------------

  full_code <- generate_code_from_GUI(params)
  template_code <- full_code[["template_code"]]
  run_code <- full_code[["run_code"]]
  combo_code <- paste0(template_code, run_code)

  timestamp <- format(Sys.time(), "%m%d%H%M%S")
  curr_func <- sub(".*HLA64::([^\\(]+)\\(.*", "\\1", run_code)
  outfile <- file.path(params$sample_folder, paste0("_", timestamp, "_", curr_func, ".R"))

  cat(combo_code, file = outfile)

  # -------------------------------
  # Display and run the code
  # -------------------------------

  cat(run_code)
  cat("\n\n")

  source(textConnection(run_code), local = TRUE)

  invisible(params)
}


