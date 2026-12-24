# HLA64 0.2.1

- **Windows compatibility:** Fixed a GUI startup error on Windows
  systems where the deprecated `wmic` utility is unavailable.
  Available drives are now detected directly using native R functions.

# HLA64 0.2.0

This update expands compensation options, and improves binding-summary outputs.

- **Custom compensation:** Added support for importing compensation matrices from CSV files, including FlowJo exports, with channel-name cleanup and integration into control, sample, batch, parallel-processing, and GUI workflows.
- **Automatic spillover detection:** The compensation function now identifies FCS spillover keywords automatically.
- **Simplified binding review:** Binding-information collection now automatically creates an original `binding_logic_0` worksheet and an editable `binding_logic` worksheet.
- **Large binding-plot exports:** Outputs exceeding 40 plot rows are automatically split into numbered PDF files.
- **Additional channel aliases:** Added recognition of `GFP-A` and `Alexa Fluor 647-A`.

**Compatibility note:** new arguments change the positional order of several function signatures, so named arguments are recommended. The `spill_key` argument has been removed from `compensation_and_renaming()`.
