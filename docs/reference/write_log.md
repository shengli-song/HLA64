# Write a Timestamped Message to a Log File

Writes a message to a specified log file with the current timestamp and
batch identifier. If `log_file` is `NULL`, no file is written.

## Usage

``` r
write_log(log_file, batch, message)
```

## Arguments

- log_file:

  Character or NULL. Path to the log file. If `NULL`, the function only
  returns invisibly without writing to a file.

- batch:

  Character. Identifier for the batch to include in the log message.

- message:

  Character. The message to write to the log file.

## Value

Invisibly returns `NULL`.

## Details

The function appends messages to the specified log file. Each log entry
is prefixed with the current time (HH:MM:SS) and the batch name.

## Examples

``` r
if (FALSE) { # \dontrun{
write_log(log_file = "experiment_log.txt", batch = "Batch01", message = "Processing started")
} # }
```
