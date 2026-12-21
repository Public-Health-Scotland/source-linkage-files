#' get nsu data from Denodo
#'
#' @param year financial year
#' @param denodo_connect The connection to the Denodo platform
#' @param BYOC_MODE BYOC_MODE
#'
#' @returns the NSU cohort from the denodo final interface
#' @export
#'
get_nsu_data <- function(year,
                         denodo_connect = denodo_connect,
                         BYOC_MODE) {
  log_slf_event(stage = "read", status = "start", type = "nsu", year = year)

  # Specify years available for running
  if (!check_year_valid(year, type = "nsu")) {
    return(tibble::tibble())
  }

  on.exit(try(DBI::dbDisconnect(denodo_connect), silent = TRUE), add = TRUE)

  nsu_data <- dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_nsu_source")
  ) %>%
    dplyr::filter(financial_year == year) %>%
    dplyr::select(
      year = "financial_year",
      anon_chi = "patient_chi",
      postcode = "patient_postcode",
      gpprac = "gpprac",
      dob = "patient_dob",
      gender = "patient_sex"
    ) %>%
    dplyr::collect() %>%
    dplyr::mutate(
      gender = as.numeric(gender)
    )

  log_slf_event(stage = "read", status = "complete", type = "nsu", year = year)

  return(nsu_data)
}
