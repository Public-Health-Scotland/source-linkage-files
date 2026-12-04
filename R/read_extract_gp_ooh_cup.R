#' Read BOXI extract GP OoH CUP from Denodo
#'
#' @inherit read_extract_acute
#'
#' @export
read_extract_gp_ooh_cup <- function(
  year,
  denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
  BYOC_MODE
) {
  log_slf_event(stage = "read", status = "start", type = "gp_ooh_cup", year = year)

  # Check and convert to calendar year
  year <- check_year_format(year, format = "fyyear")
  c_year <- convert_fyyear_to_year(check_year_format(year))

  # Specify years available for running
  if (!check_year_valid(year, type = "gpooh")) {
    return(tibble::tibble())
  }

  # Denodo disconnect
  on.exit(try(DBI::dbDisconnect(denodo_connect), silent = TRUE),
    add = TRUE
  )

  # Read Extract
  gp_ooh_cup <- dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_gp_ooh_cup_source")
  ) %>%
    # Filter by calendar year
    dplyr::filter(
      gp_ooh_sc_start_financial_year == c_year
    ) %>%
    # Rename variables
    dplyr::select(
      record_keydate1 = "gp_ooh_consultation_start_date",
      keytime1 = "gp_ooh_consultation_start_time",
      ooh_case_id = "guid",
      cup_marker = "cup_marker",
      cup_pathway = "cup_pathway_name"
    ) %>%
    # Collect
    dplyr::collect() %>%
    # Remove leading/trailing white space and convert empty strings to NA
    dplyr::mutate(across(where(is.character), ~ dplyr::na_if(trimws(.x), ""))) %>%
    # Drop duplicates
    dplyr::distinct(
      record_keydate1,
      keytime1,
      ooh_case_id,
      .keep_all = TRUE
    )

  log_slf_event(stage = "read", status = "complete", type = "gp_ooh_cup", year = year)

  return(gp_ooh_cup)
}
