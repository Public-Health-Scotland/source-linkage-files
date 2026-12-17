################################################################################ .
# run_sdl.R
################################################################################ .

################################################################################ .
# General Setup ----
################################################################################ .

logger::log_info("Run SDL starts.")

library(createslf)

library(DBI)
library(arrow)
library(data.table)
library(dbplyr)
library(dplyr)
library(fs)
library(hms)
library(janitor)
library(keyring)
library(lubridate)
library(magrittr)
library(odbc)
library(openxlsx)
library(phsmethods)
library(phsopendata)
library(purrr)
library(readr)
library(rlang)
library(rmarkdown)
library(readxl)
library(rstudioapi)
library(slfhelper)
library(stringdist)
library(stringr)
library(tibble)
library(tidyr)
library(tidyselect)
library(zoo)
library(knitr)
library(roxygen2)
library(scales)
library(spelling)
library(tarchetypes)
library(targets)
library(testthat)
library(crew)

## Detect BYOC_MODE ----
BYOC_MODE <- Sys.getenv("BYOC_MODE")
if (tolower(BYOC_MODE) %in% c("true", "t")) {
  logger::log_info("Detect run_sdl.r run on Denodo")
  BYOC_MODE <- TRUE
} else {
  logger::log_info("Detect run_sdl.r run locally")
  BYOC_MODE <- FALSE
}

## Get run_id and run_date_time ----
run_id <- Sys.getenv("run_id")
run_date_time <- Sys.getenv("run_date_time")

## Set up targets store path ----
store_path <- dplyr::if_else(
  BYOC_MODE,
  "/sdl_byoc/_targets",
  "/conf/sourcedev/Source_Linkage_File_Updates/_targets"
)

################################################################################ .
# Set variables ----
################################################################################ .

## Set variables using Control Sheets (BYOC_MODE) ----
if (BYOC_MODE) {
  control_sheet <- createslf::get_data_control_sheet(BYOC_MODE)
  if (nrow(control_sheet) > 0) {
    run_stage <- "extract"
  } else {
    control_sheet <- createslf::get_linkage_control_sheet(BYOC_MODE)
    run_stage <- control_sheet$linkage_type
  }

  # Pull PHS run ID (not used but required by PSD)
  phs_run_id <- control_sheet$phs_run_id

  # Pull reporting period & set as environment variable for createslf::end_date() function
  Sys.setenv(reporting_period = control_sheet$reporting_period)

  # Pull social care end quarter & set as environment variable for createslf::sc_end_qtr() function
  if (run_stage == "extract"){
    sc_end_qt <- control_sheet$latest_sc_submission
    if (is.na(sc_end_qt)){
      sc_end_qt <- paste0(createslf::fy(), createslf::qtr())
    }
    Sys.setenv(sc_end_qt = control_sheet$latest_sc_submission)
  }

  # Pull snapshot IDs & set as environment variable for createslf::snapshot() function
  if (run_stage == "extract"){
    snapshot_ids <- trimws(strsplit(control_sheet$snapshot_ids, ",")[[1]])
    Sys.setenv(snapshot_ids = paste0("'", snapshot_ids, "'", collapse = ","))
  } else {
    snapshot_ids <- createslf::get_linkage_snapshots(control_sheet$dataset_run_id, BYOC_MODE)
  }

  # Pull years & set as environment variable for createslf::years_to_run() function
  fys <- createslf::get_snapshot_years(snapshot_ids, BYOC_MODE)
  Sys.setenv(fys = paste(fys, collapse = ","))

  # Set benchmark for tests & set as environment variable for targets
  benchmark_run_id <- createslf::convert_run_id(
    control_sheet$benchmark_run_id, "phs_run_id", BYOC_MODE
  )

  if (run_stage == "extract"){
    Sys.setenv(benchmark_run_id = benchmark_run_id)
  }

## Set variables using System Environment (local) ----
} else {
  run_stage <- Sys.getenv("run_stage")
  benchmark_run_id <- Sys.getenv("benchmark_run_id")
}

## Set years to run ----
years <- createslf::years_to_run()

################################################################################ .
# Include reporting of last run date of ACADME ----
################################################################################ .

if (isFALSE(BYOC_MODE)) {
  denodo_connect <- createslf::get_denodo_connection(BYOC_MODE = BYOC_MODE)
}

dplyr::tbl(
  denodo_connect,
  dbplyr::in_schema("sdl", "sdl_byoc_acadme_load_detail")
) %>%
  dplyr::collect() %>%
  dplyr::mutate(load_str = format(load_date, "%Y-%m-%d %H:%M:%S")) %>%
  purrr::pwalk(function(data_mart, load_str, ...) {
    logger::log_info("{data_mart} loaded at {load_str}")
  })
if (isFALSE(BYOC_MODE)) {
  odbc::dbDisconnect(denodo_connect)
}

################################################################################ .
# Extract Processing ----
################################################################################ .

if (run_stage == "extract") {

  ## BYOC Output File Paths ----
  byoc_output_files <- get_byoc_output_files(
    years,
    types = c(
      # BOXI
      "acute",
      "ae",
      "gp_ooh",
      "homelessness",
      "maternity",
      "mh",
      "nrs_deaths",
      "outpatients",

      # Files
      "cmh",
      "dd",
      "dn",

      # Social Care
      "at",
      "ch",
      "client",
      "hc",
      "sds",
      "sc_all_at",
      "sc_all_ch",
      "sc_all_hc",
      "sc_all_sds",
      "sc_demog_lookup",

      # IT
      "chi_deaths",
      "ltc",
      "pis",

      # Costs
      "ch_cost_lookup",
      "dn_cost_lookup",
      "hc_cost_lookup",
      "ooh_cost_lookup",

      # Look-ups
      "combined_deaths",
      "gpprac_lookup",
      "homelessness_completeness",
      "postcode_lookup"
    )
  )

  ## Run targets ----
  logger::log_info("Targets started.")

  tryCatch(
    log_tar_make(
      script = "SDL_process/dummy_targets.R",
      store = store_path,
      reporter = "verbose"
    ),
    error = function(e) {
      logger::log_error("Targets failed: {conditionMessage(e)}")
      stop(e)
    }
  )
  logger::log_info("Targets finished.")

  if (isFALSE(BYOC_MODE)) {
    log_tar_message("combining_tests")
    createslf::combine_tests()
    log_tar_message("all_complete")
  }
}

################################################################################ .
# Episode Processing ----
################################################################################ .

if (run_stage == "episode") {

  ## BYOC Output File Paths ----
  byoc_output_files <- get_byoc_output_files(
    years,
    types = c(
      "ep",
      "demog_c",
      "service_c",
      "tests_ep"
    )
  )

  episode_test_results <- purrr::map(years, function(year) {
    logger::log_info(
      "Episode file processing started for {year}."
    )

    if (isFALSE(BYOC_MODE)) {
      write_console_output(
        console_outputs = console_outputs,
        file_type = "episode",
        year = year
      )
    }

    ## Create episode file ----
    log_ep_message("read_data", year)

    processed_data_list <- get_processed_data_list(
      year = year,
      type,
      BYOC_MODE = BYOC_MODE,
      run_id = run_id
    )

    log_ep_message("creating", year)

    episode_file <- create_episode_file(
      processed_data_list,
      year = year,
      BYOC_MODE = BYOC_MODE,
      run_id = run_id,
      run_date_time = run_date_time,
      write_temp_to_disk = write_temp_to_disk
    )

    episode_tests <- process_tests_episode_file(
      data = episode_file,
      year = year,
      BYOC_MODE = BYOC_MODE,
      denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
      file_location = "denodo",
      benchmark_run_id = benchmark_run_id,
      run_id = run_id,
      run_date_time = run_date_time
    )

    logger::log_info(
      "Episode file processing completed for {year}."
    )

    return(episode_tests)
  })

  episode_tests_stacked <-
    write_stacked_episode_test_results(
      test_results = episode_test_results,
      BYOC_MODE = BYOC_MODE
    )

  logger::log_info("Episode file processing finished.")
}

################################################################################ .
# Individual Processing ----
################################################################################ .

if (run_stage == "individual") {

  ## BYOC Output File Paths ----
  byoc_output_files <- get_byoc_output_files(
    years,
    types = c(
      "ind",
      "tests_indiv"
    )
  )

  logger::log_info("Individual file processing started.")

  individual_test_results <- purrr::map(
    years,
    function(year) {
      logger::log_info(
        "Individual file processing started for {year}."
      )

      if (isFALSE(BYOC_MODE)) {
        write_console_output(
          console_outputs = console_outputs,
          file_type = "individual",
          year = year
        )
      }

      # Read file from denodo
      if (isTRUE(BYOC_MODE)) {
        episode_file <- suppressMessages(read_slf_table(
          years = year,
          file_version = "episode",
          denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
          run_id = run_id,
          BYOC_MODE = BYOC_MODE
        ))

      # Read file from hscdiip
      } else {
        episode_file <- arrow::read_parquet(get_slf_episode_path(year = year))
      }

      log_ind_message("creating", year)

      ## Create Individual File ----
      individual_file <- create_individual_file(
        episode_file,
        year = year,
        write_temp_to_disk = write_temp_to_disk,
        BYOC_MODE = BYOC_MODE
      )

      individual_tests <- process_tests_individual_file(
        data = individual_file,
        year = year,
        BYOC_MODE = BYOC_MODE,
        denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
        file_location = "denodo",
        benchmark_run_id = benchmark_run_id,
        run_id = run_id,
        run_date_time = run_date_time
      )

      logger::log_info(
        "Individual file processing completed for {year}."
      )

      return(individual_tests)
    }
  )

  individual_tests_stacked <-
    write_stacked_individual_test_results(
      test_results = individual_test_results,
      BYOC_MODE = BYOC_MODE
    )

  logger::log_info("Individual file processing finished.")
}

logger::log_info("Run SDL ended.")
