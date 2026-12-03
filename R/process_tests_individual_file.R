#' Process Individual file tests
#'
#' @description Takes the processed individual file and produces
#' a test comparison with the previous data. This is returned for stacking in BYOC
#' mode or written to disk as an xlsx in local mode.
#'
#' @inherit process_tests_episode_file
#'
#' @export
process_tests_individual_file <- function(data,
                                          year,
                                          BYOC_MODE = FALSE,
                                          denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
                                          file_location = "denodo",
                                          benchmark_run_id = NA,
                                          run_id = NA,
                                          run_date_time = NA) {
  log_slf_event(stage = "test", status = "start", type = "ind", year = year)

  # Check file_location argument is valid
  file_location <- match.arg(file_location, c("denodo", "hscdiip")) # TODO: Will this be in sourcedev?

  # Check data is being pulled from Denodo if in BYOC mode
  if (isTRUE(BYOC_MODE) && file_location == "hscdiip") {
    file_location <- "denodo"
    message("\u2139 Data must come from Denodo in BYOC mode.")
  }

  # Check benchmark_run_id is provided if pulling data from Denodo
  if (file_location == "denodo" && (is.na(benchmark_run_id) | is.null(denodo_connect))) {
    stop("`benchmark_run_id` and `denodo_connect` must be provided if using data from Denodo.")
  }

  # Don't need benchmark_run_id for hscdiip
  if (file_location == "hscdiip") {
    benchmark_run_id <- NA
  }

  data <- data %>%
    dplyr::select(
      "year",
      "anon_chi",
      "gender",
      "postcode",
      "dob",
      "hbrescode",
      "health_net_cost",
      slfhelper::ltc_vars,
      dplyr::contains(c(
        "beddays",
        "cost",
        "episodes",
        "attendances",
        "admissions",
        "cases",
        "consultations"
      ))
    )

  # Read file from denodo
  if (file_location == "denodo") {
    old_data <- suppressMessages(read_slf_table(
      years = year,
      file_version = "individual",
      denodo_connect = denodo_connect,
      col_select = dplyr::all_of(names(data)),
      run_id = benchmark_run_id,
      BYOC_MODE = BYOC_MODE
    ))

    # Read file from hscdiip
  } else {
    old_data <- suppressMessages(slfhelper::read_slf_individual(
      year = year,
      col_select = dplyr::all_of(names(data))
    ))
  }

  comparison <- produce_test_comparison(
    old_data = produce_individual_file_tests(old_data),
    new_data = produce_individual_file_tests(data)
  ) %>%
    dplyr::mutate(
      benchmark_run_id = benchmark_run_id,
      run_id = run_id,
      run_date_time = run_date_time,
      year = year
    ) %>%
    dplyr::select(
      "year",
      "measure",
      "value_old",
      "value_new",
      "difference",
      "pct_change",
      "issue",
      "run_id",
      "run_date_time",
      "benchmark_run_id"
    ) %>%
    write_tests_xlsx(
      sheet_name = stringr::str_glue({
        "indiv_file_{year}"
      }),
      year = year,
      workbook_name = "indiv_file",
      BYOC_MODE = BYOC_MODE
    )

  log_slf_event(stage = "test", status = "complete", type = "ind", year = year)

  return(comparison)
}

#' Source Extract Tests
#'
#' @description Produce a set of tests which can be used by most
#' of the extracts.
#' This will produce counts of various demographics
#' using [create_demog_test_flags()] counts of episodes for every `hbrescode`
#' using [create_hb_test_flags()], a total cost for each `hbrescode` using
#' [create_hb_cost_test_flags()].
#' It will also produce various summary statistics for bedday, cost and
#' episode date variables.
#'
#' @param data new or old data for testing summary flags
#' (data is from [get_source_extract_path()])
#'
#' @return a dataframe with a count of each flag
#' from [calculate_measures()]
produce_individual_file_tests <- function(data) {
  names(data) <- tolower(names(data))

  test_flags <- data %>%
    # use functions to create HB and partnership flags
    create_demog_test_flags() %>%
    create_hb_test_flags(.data$hbrescode) %>%
    create_hb_cost_test_flags(.data$hbrescode, .data$health_net_cost) %>%
    # keep variables for comparison
    dplyr::select(c("unique_anon_chi":dplyr::last_col())) %>%
    # use function to sum new test flags
    calculate_measures(measure = "sum")

  all_measures <- data %>%
    calculate_measures(
      vars = c(
        "beddays",
        "cost",
        "episodes",
        "attendances",
        "admissions",
        "cases",
        "consultations"
      ),
      measure = "all"
    )

  min_max_measures <- data %>%
    calculate_measures(
      vars = c(
        "health_net_cost"
      ),
      measure = "min-max"
    )

  sum_measures <- data %>%
    dplyr::select(slfhelper::ltc_vars) %>%
    calculate_measures(
      vars = c(
        slfhelper::ltc_vars
      ),
      measure = "sum"
    )

  dup_anon_chi <- data.frame(
    measure = "duplicated anon_chi number",
    value = duplicated(data$anon_chi) %>%
      sum() %>% as.integer()
  )

  join_output <- list(
    test_flags,
    all_measures,
    min_max_measures,
    sum_measures,
    dup_anon_chi
  ) %>%
    purrr::reduce(dplyr::full_join, by = c("measure", "value"))

  return(join_output)
}
