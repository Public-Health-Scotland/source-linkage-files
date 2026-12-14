#' Get processed data
#'
#' @description Returns the processed data (either from the local filepath or
#' the SDL table) for a given year and dataset type.
#'
#' @param type Type code for the dataset required.
#' @param BYOC_MODE FALSE pulls data from local file, TRUE pulls data from Denodo.
#' @param update Update to pull data for (only relevant for lookups when BYOC_MODE = FALSE).
#' @param year Financial year to pull data for.
#' @param run_id run_id to filter data for (only relevant when BYOC_MODE = TRUE).
#' @param denodo_connect Connection to Denodo (only relevant when BYOC_MODE = TRUE).
#'
#' @return A [tibble][tibble::tibble-package] the processed extract.
#'
#' @export
get_sdl_processed_data <- function(
    type,
    BYOC_MODE,
    update = latest_update(),
    year = NULL,
    run_id = NULL,
    denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE)
) {

  if(!is.null(year)){
    year <- check_year_format(year)
  }

  if (isFALSE(BYOC_MODE)) {
    filepath <- if (type == "ltc") {
      get_ltcs_path(year, BYOC_MODE = BYOC_MODE)
    } else if (type == "postcode_lookup") {
      get_slf_postcode_path(update = update, BYOC_MODE = BYOC_MODE)
    } else if (type == "gpprac_lookup") {
      get_slf_gpprac_path(update = update, BYOC_MODE = BYOC_MODE)
    } else if (type == "client") {
      get_sc_client_lookup_path(year, update = update, BYOC_MODE = BYOC_MODE)
    } else if (type == "combined_deaths") {
      get_combined_slf_deaths_lookup_path(update = update, BYOC_MODE = BYOC_MODE)
    } else if (type == "sc_demog_lookup") {
      get_sc_demog_lookup_path(update = update, BYOC_MODE = BYOC_MODE)
    } else if (type == "chi_deaths") {
      get_slf_chi_deaths_path(update = update, BYOC_MODE = BYOC_MODE)
    } else {
      get_source_extract_path(year, type, BYOC_MODE = BYOC_MODE)
    }

    data <- read_file(filepath)

  } else {

    if (is.null(run_id)) {
      rlang::abort("`run_id` must be supplied when `BYOC_MODE = TRUE`.")
    }

    on.exit(try(DBI::dbDisconnect(denodo_connect), silent = TRUE), add = TRUE)

    data <- dplyr::tbl(
      denodo_connect,
      dbplyr::in_schema("sdl", get_sdl_names(type, "processed"))) %>%
      # Filter run_id
      dplyr::filter(.data$run_id == .env$run_id)

    if (!is.null(year)) {
      # Filter year if not all
      previous_extract <- previous_extract %>%
        dplyr::filter(.data$year == year)
    }

    # Collect
    previous_extract <- previous_extract %>%
      dplyr::collect()
  }

  return(data)
}
