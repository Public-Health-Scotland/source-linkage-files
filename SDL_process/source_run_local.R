library(odbc)

Sys.setenv(
  run_stage = "extract", # "extract", "episode" or "individual"
  reporting_period = "Dec2026", # MMMYYYY e.g. "Dec2026"
  fys = "2019", # Calendar years separated by comma e.g. "2019,2020,2021"
  benchmark_run_id = 3, # PHS run ID to compare to for tests. Only required if using data from Denodo.
  benchmark_comparison_type = "episode", # "extract", "episode" or "individual". Only required for extract processing.
  writ_to_disk = FALSE # Whether or not to write files locally
)

source("SDL_process/run_sdl.r")
