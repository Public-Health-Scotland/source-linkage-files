#' Read CMH extract
#'
#' @inherit read_extract_acute
#'
#' @export
read_extract_cmh <- function(
  year,
  denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
  BYOC_MODE
) {
  log_slf_event(stage = "read", status = "start", type = "cmh", year = year)

  # Check year
  year <- check_year_format(year, format = "fyyear")

  # Specify years available for running
  if (!check_year_valid(year, type = "cmh")) {
    return(tibble::tibble())
  }

  # Denodo disconnect
  on.exit(try(DBI::dbDisconnect(denodo_connect), silent = TRUE), add = TRUE)

  # Read extract
  extract_cmh <- dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_cmh_source")
  ) %>%
    # Filter by year
    dplyr::filter(
      .data$year == .env$year
    ) %>%
    # Rename variables
    dplyr::select(
      anon_chi = "anon_chi",
      dob = "patient_dob",
      gender = "gender",
      postcode = "patient_postcode",
      hbrescode = "nhs_board_of_residence_code_9",
      hscp = "patient_hscp_code_current",
      gpprac = "practice_code",
      hbtreatcode = "treatment_nhs_board_code_9",
      record_keydate1 = "contact_date",
      keytime1 = "contact_start_time",
      duration = "duration_of_contact",
      location = "location_of_contact",
      diag1 = "main_aim_of_contact",
      diag2 = "other_aim_of_contact_1",
      diag3 = "other_aim_of_contact_2",
      diag4 = "other_aim_of_contact_3",
      diag5 = "other_aim_of_contact_4",
      year = "year"
    ) %>%
    # Collect
    dplyr::collect() %>%
    # Convert "NA" to NA
    dplyr::mutate(across(where(is.character), ~ dplyr::na_if(.x, "NA")))

  log_slf_event(stage = "read", status = "complete", type = "cmh", year = year)

  return(extract_cmh)
}
