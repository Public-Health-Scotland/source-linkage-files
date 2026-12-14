#' Process tests locally for existing extracts
#'
#' @description This script retrieves a processed extract and produces
#' a test comparison with the previous data. This is written to disk as an xlsx.
#'
#' @param types Extract types to create tests for.
#' @param years Years to create tests for.
#' @param data_location Whether the current data is from hscdiip or Denodo.
#' @param data_run_id If data_location = "denodo", ID to filter the current data for.
#' @param comparison_location Whether the previous data is from hscdiip or Denodo.
#' @param comparison_run_id If comparison_location = "denodo", ID to filter the previous data for.
#' @param comparison_type Whether the previous data is an episode/individual file or an extract.
#'
#' @export
process_tests_manual <- function(
    types = c(
      "ltc",
      "postcode_lookup",
      "gpprac_lookup",
      "client",
      "acute",
      "ae",
      "cmh",
      "chi_deaths",
      "nrs_deaths",
      "dd",
      "dn",
      "gp_ooh",
      "homelessness",
      "maternity",
      "mh",
      "outpatients",
      "pis",
      "at",
      "ch",
      "hc",
      "sc_demog_lookup",
      "sds"),
    years = years_to_run(),
    data_location = "hscdiip",
    data_run_id = NULL,
    comparison_location = "hscdiip",
    comparison_run_id = NULL,
    comparison_type = "episode"){

  for (type in types){
    if(type %in% c("postcode_lookup", "gpprac_lookup", "sc_demog_lookup", "chi_deaths")){
      get_sdl_processed_data(
        type = type,
        BYOC_MODE = ifelse(data_location == "denodo", TRUE, FALSE),
        year = NULL,
        run_id = data_run_id,
        denodo_connect = get_denodo_connection(BYOC_MODE = FALSE)
      ) %>%
        process_tests(
          BYOC_MODE = FALSE,
          file_location = comparison_location,
          benchmark_comparison_type = comparison_type,
          benchmark_run_id = comparison_run_id)

    } else {
      for (year in years){
        get_sdl_processed_data(
          type = type,
          BYOC_MODE = ifelse(data_location == "denodo", TRUE, FALSE),
          year = year,
          run_id = data_run_id,
          denodo_connect = get_denodo_connection(BYOC_MODE = FALSE)
        ) %>%
          process_tests(
            year = year,
            BYOC_MODE = FALSE,
            file_location = comparison_location,
            benchmark_comparison_type = comparison_type,
            benchmark_run_id = comparison_run_id)
      }
    }
  }
  createslf::combine_tests()
}
