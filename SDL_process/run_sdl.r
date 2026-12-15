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
  # Data Control Sheet
  data_control_sheet <- dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_byoc_data_control_sheet")
  ) %>%
    dplyr::collect()

  # FOR TESTING ONLY!!! ----
  data_control_sheet <- data.frame(
    date_of_request = lubridate::dmy(01122026),
    phs_run_id = "control_sheet_test",
    reporting_period = "Dec2026",
    sc_end_qtr = "2026Q1",
    snapshot_ids = "1920byoc",
    run_description = "Testing control sheet implementation.",
    logger_level = NA,
    benchmark_run_id = 3
  )

  # Set up for extract processing
  if (nrow(data_control_sheet) > 0) {
    # Set run stage
    run_stage <- "extract"

    # Pull PHS run ID
    phs_run_id <- data_control_sheet$phs_run_id

    # Pull reporting period & set as environment variable
    Sys.setenv(reporting_period = data_control_sheet$reporting_period)

    # Snapshot Control Sheet
    snapshot_metadata <- dplyr::tbl(
      denodo_connect,
      dbplyr::in_schema("sdl", "sdl_byoc_snapshot_control_sheet") # TODO: Change to sdl_byoc_snapshot_metadata?
    ) %>%
      dplyr::collect()

    # FOR TESTING ONLY!!! ----
    snapshot_metadata <- data.frame(
      date_of_request = c(lubridate::dmy(01122026)),
      snapshot_id = c("base", "1920byoc"),
      snapshot_label = c("Full Update", "Partial update (2019/20 only)"),
      fys = c("None", "2019")
    )

    # Pull snapshots
    snapshot_ids <- trimws(strsplit(data_control_sheet$snapshot_ids, ",")[[1]])

    # Pull years included in snapshots
    fys <- snapshot_metadata %>%
      dplyr::filter(snapshot_id %in% snapshot_ids) %>%
      dplyr::pull(fys) %>%
      paste(collapse = ",") %>%
      strsplit(",") %>%
      unlist() %>%
      stringr::str_trim() %>%
      unique()

    # If "None", snapshot includes all years (2014/15 to current)
    if ("none" %in% tolower(fys)) {
      end_year <- as.integer(
        stringr::str_sub(
          phsmethods::extract_fin_year(end_date()),
          3, 4
        )
      )
      fys <- paste0(14:end_year, 15:(end_year + 1))
    } else {
      fys <- createslf::convert_year_to_fyyear(fys)
    }

    # Set environment variables
    Sys.setenv(
      snapshot_ids = paste(snapshot_ids, collapse = ","),
      fys = paste(fys, collapse = ","),
      benchmark_run_id = createslf::convert_run_id(
        data_control_sheet$benchmark_run_id, "phs_run_id", BYOC_MODE
      ),
      sc_end_qtr = data_control_sheet$sc_end_qtr
    )

    # Set up for episode/individual processing
  } else {
    # Linkage Control Sheet
    linkage_control_sheet <- dplyr::tbl(
      denodo_connect,
      dbplyr::in_schema("sdl", "sdl_byoc_linkage_control_sheet")
    ) %>%
      dplyr::collect()

    # FOR TESTING ONLY!!! ----
    linkage_control_sheet <- data.frame(
      dataset_run_id = "control_sheet_test",
      reporting_period = "Dec2026",
      date_of_request = lubridate::dmy(05122026),
      linkage_type = "episode",
      linkage_description = "Create episode file for December update.",
      logger_level = NA,
      publish_flag = NA,
      benchmark_run_id = 3
    )

    # Set run stage
    run_stage <- linkage_control_sheet$linkage_type

    # Pull reporting period & set as environment variable
    Sys.setenv(reporting_period = linkage_control_sheet$reporting_period)

    # Set run id for extracts to use in linkage
    phs_run_id <- linkage_control_sheet$dataset_run_id
    extract_run_id <- createslf::convert_run_id(phs_run_id, "phs_run_id", BYOC_MODE)

    # Set benchmark for tests
    benchmark_run_id <- createslf::convert_run_id(
      linkage_control_sheet$benchmark_run_id, "phs_run_id", BYOC_MODE
    )
  }

  ## Set variables using System Environment (local) ----
} else {
  run_stage <- Sys.getenv("run_stage")
}

################################################################################ .
## Include reporting of last run date of ACADME ----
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
  ## Set up years to run ----
  years <- createslf::years_to_run()

  ## Build BYOC Output File Paths ----
  # When development is complete change to `types = "byoc_input_files"`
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

  # Run targets ----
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
  years_to_run <- x # TODO: Decide how to set years for episode processing

  ## Build BYOC Output File Paths ----
  byoc_output_files <- get_byoc_output_files(
    years_to_run,
    types = c(
      "ep",
      "demog_c",
      "service_c",
      "tests_ep"
    )
  )

  episode_test_results <- purrr::map(years_to_run, function(year) {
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

    ## Read processed data and create episode file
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
  years_to_run <- x # TODO: Decide how to set years for episode processing

  ## Build BYOC Output File Paths ----
  byoc_output_files <- get_byoc_output_files(
    years_to_run,
    types = c(
      "ind",
      "tests_indiv"
    )
  )

  logger::log_info("Individual file processing started.")

  individual_test_results <- purrr::map(
    years_to_run,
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
