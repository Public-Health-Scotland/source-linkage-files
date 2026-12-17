#' Get Data Control Sheet
#'
#' @description Reads the data control sheet from Denodo.
#'
#' @param BYOC_MODE BYOC_MODE
#' @param denodo_connect Connection to Denodo
#'
#' @return SDL BYOC Data control sheet as a tibble.
#' @export
#' @family control sheet functions
get_data_control_sheet <- function(
    BYOC_MODE,
    denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE)){
  dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_byoc_data_control_sheet")
  ) %>%
    dplyr::collect()

  # FOR TESTING EXTRACT PROCESSING ONLY!!! ----
  data.frame(
    date_of_request = lubridate::dmy(01122026),
    phs_run_id = "dec26_extract",
    latest_sc_submission = "2026Q1",
    reporting_period = "Dec2026",
    snapshot_ids = "PHS-test-5,PHS-test-4",
    run_description = "Process extracts for testing control sheet.",
    benchmark_run_id = "run_260815",
    logger_level = NA
  )
}


#' Get Linkage Control Sheet
#'
#' @description Reads the linkage control sheet from Denodo.
#'
#' @param BYOC_MODE BYOC_MODE
#' @param denodo_connect Connection to Denodo
#'
#' @return SDL BYOC Linkage control sheet as a tibble.
#' @export
#' @family control sheet functions
get_linkage_control_sheet <- function(
    BYOC_MODE,
    denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE)){
  dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_byoc_linkage_control_sheet")
  ) %>%
    dplyr::collect()

  # FOR TESTING EPISODE PROCESSING ONLY!!! ----
  data.frame(
    date_of_request = lubridate::dmy(05122026),
    phs_run_id = "dec26_episode",
    reporting_period = "Dec2026",
    dataset_run_id = "dec26_extract",
    linkage_type = "episode",
    linkage_description = "Process episode file for testing control sheet.",
    benchmark_run_id = "dec26_episode", # Testing against itself since there is no previous extract
    logger_level = NA,
    publish_flag = NA
  )

  # FOR TESTING INDIVIDUAL PROCESSING ONLY!!! ----
  control_sheet <- data.frame(
    date_of_request = lubridate::dmy(05122026),
    phs_run_id = "dec26_individual",
    reporting_period = "Dec2026",
    dataset_run_id = "dec26_episode",
    linkage_type = "individual",
    linkage_description = "Process individual file for testing control sheet.",
    benchmark_run_id = "dec26_individual", # Testing against itself since there is no previous extract
    logger_level = NA,
    publish_flag = NA
  )
}


#' Get Snapshot Metadata Table
#'
#' @description Reads the snapshot metadata table from Denodo.
#'
#' @param BYOC_MODE BYOC_MODE
#' @param denodo_connect Connection to Denodo
#'
#' @return SDL BYOC snapshot metadata table as a tibble.
#' @export
#' @family control sheet functions
get_snapshot_metadata <- function(
    BYOC_MODE,
    denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE)){
  # dplyr::tbl(
  #   denodo_connect,
  #   dbplyr::in_schema("sdl", "sdl_byoc_snapshot_metadata") # TODO: Check table name. Currently does not exist.
  # ) %>%
  #   dplyr::collect()

  # FOR TESTING ONLY!!! ----
  data.frame(
    date_of_request = c(lubridate::dmy(01122026)),
    snapshot_id = c("PHS-test-4", "PHS-test-5", "PHS-test-6"),
    snapshot_label = c("Full Update", "Partial update (17/18 onwards)", "Partial update (24/25 onwards)"),
    fys = c("None", "2017,2018,2019,2020,2021,2022,2023,2024", "2024,2025,2026"),
    created_at = c(lubridate::dmy(01122026))
  )
}


#' Get Run Metadata Table
#'
#' @description Reads the run metadata table from Denodo.
#'
#' @param BYOC_MODE BYOC_MODE
#' @param denodo_connect Connection to Denodo
#'
#' @return SDL BYOC run metadata table as a tibble.
#' @export
#' @family control sheet functions
get_run_metadata <- function(
    BYOC_MODE,
    denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE)){
  dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_run_metadata")
  ) %>%
  dplyr::collect()

  # FOR TESTING ONLY!!! ----
  data.frame(
    run_id = c(3, 4),
    run_start_time = c(lubridate::dmy(01122026), lubridate::dmy(05122026)),
    run_end_time = c(lubridate::dmy(01122026), lubridate::dmy(05122026)),
    run_outcome = c("COMPLETE", "COMPLETE"),
    phs_run_id = c("dec26_extract", "dec26_episode"),
    dataset_run_id = c(NA, "dec26_extract"),
    date_of_request = c(lubridate::dmy(01122026), lubridate::dmy(05122026)),
    latest_sc_submission = c("2026Q1", NA),
    reporting_period = c("Dec2026", "Dec2026"),
    snapshot_ids = c("PHS-test-5,PHS-test-4", NA),
    run_description = c("Process extracts for testing control sheet.", "Process episode file for testing control sheet."),
    benchmark_run_id = c("run_260815", "dec26_episode"),
    logger_level = c(NA, NA)
  )
}


#' Get Years from Snapshot IDs
#'
#' @description Returns a list of financial years given a list of snapshot IDs.
#'
#' @param snapshot_ids List of snapshot IDs from a control sheet or metadata table
#' @param BYOC_MODE BYOC_MODE
#' @param denodo_connect Connection to Denodo
#'
#' @return A list of financial years.
#' @export
#' @family control sheet functions
get_snapshot_years <- function(
    snapshot_ids,
    BYOC_MODE,
    denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE)){
  snapshot_metadata <- get_snapshot_metadata(BYOC_MODE)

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
      stringr::str_sub(phsmethods::extract_fin_year(end_date()), 3, 4)
    )
    fys <- paste0(14:end_year, 15:(end_year + 1))
  } else {
    fys <- convert_year_to_fyyear(fys)
  }
  return(fys)
}


#' Get Snapshot IDs from Dataset IDs
#'
#' @description Returns a list of snapshot IDs given a dataset run ID.
#'
#' @param dataset_run_id A dataset run ID from a control sheet or metadata
#' table
#' @param BYOC_MODE BYOC_MODE
#' @param denodo_connect Connection to Denodo
#'
#' @return A list of snapshot IDs
#' @export
#' @family control sheet functions
get_linkage_snapshots <- function(
    dataset_id,
    BYOC_MODE,
    denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE)){
  run_metadata <- get_run_metadata(BYOC_MODE)

  snapshot_ids <- run_metadata %>%
    dplyr::filter(phs_run_id == dataset_id) %>%
    dplyr::pull(snapshot_ids)

  if(is.na(snapshot_ids)){
    dataset_id <- run_metadata %>%
      dplyr::filter(phs_run_id == dataset_id) %>%
      dplyr::pull(dataset_run_id)

    snapshot_ids <- run_metadata %>%
      dplyr::filter(phs_run_id == dataset_id) %>%
      dplyr::pull(snapshot_ids)
  }

  snapshot_ids <- trimws(strsplit(snapshot_ids, ",")[[1]])
  return(snapshot_ids)
}
