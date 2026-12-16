# run_sdl.R

# Setup ----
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
# Set up logger and system environment variable BYOC_MODE
if (tolower(BYOC_MODE) %in% c("true", "t")) {
  logger::log_info("Detect run_sdl.r run on Denodo")
  BYOC_MODE <- TRUE
} else {
  logger::log_info("Detect run_sdl.r run locally")
  BYOC_MODE <- FALSE
}

# ## Set up targets store path ----
# store_path <- dplyr::if_else(
#   BYOC_MODE,
#   "/sdl_byoc/_targets",
#   "/conf/sourcedev/Source_Linkage_File_Updates/_targets"
# )

## Set up run_id and run_date_time ----
# run_id <- Sys.getenv("run_id")
# run_date_time <- Sys.getenv("run_date_time")
run_date_time <- script_run_time
run_id <- 3L

## Include reporting of last run date of ACADME ----
if (isFALSE(BYOC_MODE)) {
  denodo_connect <- createslf::get_denodo_connection(BYOC_MODE = BYOC_MODE)
}
dplyr::tbl(
  denodo_connect,
  dbplyr::in_schema("sdl", "sdl_byoc_acadme_load_detail")
) %>%
  dplyr::collect() %>%
  # Optional: Format the date to look clean first
  dplyr::mutate(load_str = format(load_date, "%Y-%m-%d %H:%M:%S")) %>%
  purrr::pwalk(function(data_mart, load_str, ...) {
    logger::log_info("{data_mart} loaded at {load_str}")
  })
if (isFALSE(BYOC_MODE)) {
  odbc::dbDisconnect(denodo_connect)
}

## Set up years to run ----
# years <- createslf::years_to_run()
year <- "1920"

## Set up for episode file ----
write_temp_to_disk <- FALSE
console_outputs <- FALSE

## Build BYOC Output File Paths ----
byoc_output_files <- get_byoc_output_files(
  year,
  types = c(
    "ep",
    "ind",
    "demog_c",
    "service_c"
    # "ae",
    # "acute",
    # "cmh",
    # "dd",
    # "dn",
    # "dn_cost_lookup",
    # "gp_ooh",
    # "homelessness",
    # "homelessness_completeness",
    # "ltc",
    # "maternity",
    # "mh",
    # "nrs_deaths",
    # "ooh_cost_lookup",
    # "outpatients",

    # # Year-Specific Social Care
    # "at",
    # "ch",
    # "hc",
    # "sds",
    # # All-Year Social Care
    # "sc_all_at",
    # "sc_all_ch",
    # "sc_all_hc",
    # "sc_all_sds",
    # "sc_demog_lookup",
    # # Deaths (for Care Homes)
    # "chi_deaths",
    # "nrs_deaths",
    # "combined_deaths",
    # # Costs
    # "ch_cost_lookup",
    # "hc_cost_lookup",
    # # Look-ups
    # "postcode_lookup",
    # "gpprac_lookup"
  )
)
# # using homelessness for test purpose. When development is complete,
# # we change to "types = "byoc_input_files""
# # can always use any other type for testing also
#
# # targets ----
# logger::log_info("Targets started.")
#
# tryCatch(
#   log_tar_make(
#     script = "SDL_process/dummy_targets.R",
#     store = store_path,
#     reporter = "verbose"
#   ),
#   error = function(e) {
#     logger::log_error("Targets failed: {conditionMessage(e)}")
#     stop(e)
#   }
# )
# logger::log_info("Targets finished.")
#
# logger::log_info("Run SDL ended.")


# Episode File processing ----

# logger::log_info("Episode file processing started.")
#
# if (isFALSE(BYOC_MODE)) {
#   write_console_output(
#     console_outputs = console_outputs,
#     file_type = "episode",
#     year = year
#   )
# }

# ## Read processed data and create episode file
# log_ep_message("read_data", year)
#
# processed_data_list <- get_processed_data_list(
#   year = year,
#   type,
#   BYOC_MODE = BYOC_MODE,
#   run_id = run_id
# )
#
# log_ep_message("creating", year)
#
# episode_file <- create_episode_file(processed_data_list,
#                                     year = year,
#                                     BYOC_MODE = BYOC_MODE,
#                                     run_id = run_id,
#                                     run_date_time = run_date_time,
#                                     write_temp_to_disk = write_temp_to_disk
# )
#
# logger::log_info(
#   "Episode file processing completed for {year}."
# )


# Individual File processing ----

logger::log_info("Individual file processing started.")

if (isFALSE(BYOC_MODE)) {
  write_console_output(
    console_outputs = console_outputs,
    file_type = "individual",
    year = year
  )
}

log_ind_message("start", year)

# read processed episode file
log_ind_message("read_data", year)
episode_file <- arrow::read_parquet(get_slf_episode_path(year, BYOC_MODE))

# Start processing individual file
log_ind_message("creating", year)
individual_file <- create_individual_file(episode_file = episode_file,
                                          year = year,
                                          BYOC_MODE = BYOC_MODE,
                                          run_id = run_id,
                                          run_date_time = run_date_time,
                                          write_temp_to_disk = write_temp_to_disk)

log_ind_message("complete", year)

