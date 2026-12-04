#' Read BOXI extracts AE CUP
#'
#' @inherit read_extract_ae
#'
#' @export
read_extract_ae_cup <- function(
  year,
  denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
  BYOC_MODE
) {
  log_slf_event(stage = "read", status = "start", type = "ae_cup", year = year)

  # Check and convert to calendar year
  year <- check_year_format(year, format = "fyyear")
  c_year <- convert_fyyear_to_year(year)

  # Specify years available for running
  if (!check_year_valid(year, type = "ae")) {
    return(tibble::tibble())
  }

  # Denodo disconnect
  on.exit(try(DBI::dbDisconnect(denodo_connect), silent = TRUE), add = TRUE)

  # Read extract
  ae_cup_file <- dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_ae_ucd_cup_source")
  ) %>%
    # Filter by calendar year
    dplyr::filter(
      ed_arrival_financial_year == c_year,
      (significant_facility_code == "32" | is.na(significant_facility_code))
    ) %>%
    # Rename variables
    dplyr::select(
      record_keydate1 = "ed_arrival_date",
      keytime1 = "ed_arrival_time",
      record_keydate2 = "ed_discharge_date",
      keytime2 = "ed_discharge_time",
      case_ref_number = "ed_case_reference_number",
      cup_marker = "cup_marker",
      cup_pathway = "cup_pathway_name"
    ) %>%
    # Collect
    dplyr::collect() %>%
    # Remove leading/trailing white space and convert empty strings to NA
    dplyr::mutate(across(where(is.character), ~ dplyr::na_if(trimws(.x), "")))

  log_slf_event(stage = "read", status = "complete", type = "ae_cup", year = year)

  return(ae_cup_file)
}
