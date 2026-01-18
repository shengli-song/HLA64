# Start a Background Log Monitor (Cross-Platform)

Launches a background process that continuously reads new lines from a
shared log file and prints them to the console in real time. The monitor
automatically stops when all batches are completed.

## Usage

``` r
start_log_monitor(log_file, total_batches, interval = 3)
```

## Arguments

- log_file:

  Character. Path to the shared log file written by worker processes.

- total_batches:

  Integer. Total number of batches expected to finish.

- interval:

  Numeric. Time interval (in seconds) between log checks. Default is 3.

## Value

A `callr` background process handle. Use `monitor$is_alive()` to check
status or `monitor$kill()` to stop it manually.

## Details

This version automatically adjusts `stdout` and `stderr` behavior for
Windows and Unix-like systems to reduce startup messages while
preserving real-time console output.
