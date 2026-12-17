#' Raw Home Care Costs Data
#'
#' @description Return the data for Home Care raw costs.
#'
#' @param denodo_connect Connection to denodo
#' @param BYOC_MODE BYOC MODE
#'
#' @return a [tibble][tibble::tibble-package].
#' @export
#'
#' @family lookup files
get_hc_raw_costs_data <- function(
  denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
  BYOC_MODE
) {
  log_slf_event(stage = "read", status = "start", type = "hc_cost_lookup", year = "all")

  # Disconnect from denodo
  on.exit(try(DBI::dbDisconnect(denodo_connect), silent = TRUE), add = TRUE)

  # Read data
  raw_hc_costs_data <- dplyr::tbl(
    denodo_connect,
    dbplyr::in_schema("sdl", "sdl_hc_cost_lookup_source")
  ) %>%
    # Rename variables
    dplyr::select(
      gss_code = "gss_code",
      local_authority = "local_authority",
      year = "year",
      hourly_cost = "hourly_cost"
    ) %>%
    # Collect
    dplyr::collect() %>%
    # Convert "NA" to NA
    dplyr::mutate(across(where(is.character), ~ dplyr::na_if(.x, "NA")))

  log_slf_event(stage = "read", status = "complete", type = "hc_cost_lookup", year = "all")

  return(raw_hc_costs_data)
}
