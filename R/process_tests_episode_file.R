#' Process Episode file tests
#'
#' @description Takes the processed episode file and produces
#' a test comparison with the previous data. This is returned for stacking in BYOC
#' mode or written to disk as an xlsx in local mode.
#'
#' @param data Data to test
#' @param year Financial year
#' @param BYOC_MODE BYOC_MODE
#' @param denodo_connect Connection to Denodo
#' @param file_location Location of file - denodo or local
#' @param benchmark_run_id benchmark_run_id
#' @param run_id run_id
#' @param run_date_time run_date_time
#'
#' @export
process_tests_episode_file <- function(data,
                                       year,
                                       BYOC_MODE = FALSE,
                                       denodo_connect = get_denodo_connection(BYOC_MODE = BYOC_MODE),
                                       file_location = "denodo",
                                       benchmark_run_id = NA,
                                       run_id = NA,
                                       run_date_time = NA) {
  log_slf_event(stage = "test", status = "start", type = "ep", year = year)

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

  # TODO: Remove when ep file has a run_id
  benchmark_run_id <- NA

  data <- data %>%
    dplyr::select(
      "year",
      "anon_chi",
      "gender",
      "postcode",
      "hbtreatcode",
      "hscp2018",
      "dob",
      "recid",
      "yearstay",
      "record_keydate1",
      "record_keydate2",
      dplyr::contains(c("beddays", "cost", "cij")),
      slfhelper::ltc_vars,
      paste0(slfhelper::ltc_vars, "_date")
    )

  # Read file from denodo
  if (file_location == "denodo") {
    old_data <- suppressMessages(read_slf_table(
      years = year,
      file_version = "episode",
      denodo_connect = denodo_connect,
      col_select = dplyr::all_of(names(data)),
      run_id = benchmark_run_id,
      BYOC_MODE = BYOC_MODE
    ))

    # Read file from hscdiip
  } else {
    old_data <- suppressMessages(slfhelper::read_slf_episode(
      year = year,
      col_select = dplyr::all_of(names(data))
    ))
  }

  comparison <- dplyr::bind_rows(
    produce_test_comparison(
      old_data = produce_episode_file_tests(old_data),
      new_data = produce_episode_file_tests(data),
      recid = TRUE
    ) %>%
      dplyr::arrange(.data[["recid"]]),
    produce_episode_file_ltc_tests(data, old_data, year)
  ) %>%
    dplyr::mutate(
      benchmark_run_id = benchmark_run_id,
      run_id = run_id,
      run_date_time = run_date_time,
      year = year
    ) %>%
    dplyr::select(
      "year",
      "recid",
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
        "ep_file_{year}"
      }),
      year = year,
      workbook_name = "ep_file",
      BYOC_MODE = BYOC_MODE
    )

  log_slf_event(stage = "test", status = "complete", type = "ep", year = year)

  return(comparison)
}

#' Source Extract Tests
#'
#' @description Produce a set of tests which can be used by most
#' of the extracts.
#' This will produce counts of various demographics
#' using [create_demog_test_flags()] counts of episodes for every `hbtreatcode`
#' using [create_hb_test_flags()], a total cost for each `hbtreatcode` using
#' [create_hb_cost_test_flags()].
#' It will also produce various summary statistics for bedday, cost and
#' episode date variables.
#'
#' @param data new or old data for testing summary flags
#' (data is from [get_source_extract_path()])
#' @param sum_mean_vars variables used when selecting
#' 'all' measures from [calculate_measures()]
#' @param max_min_vars variables used when selecting
#' 'min-max' from [calculate_measures()]
#'
#' @return a dataframe with a count of each flag
#' from [calculate_measures()]
#'
#' @family extract test functions
#' @seealso [create_hb_test_flags()],
#' [create_hscp_test_flags()] and [create_hb_cost_test_flags()]
#' for creating test flags
#' @seealso calculate_measures
#' @export
produce_episode_file_tests <- function(data,
                                       sum_mean_vars = c("beddays", "cost", "yearstay"),
                                       max_min_vars = c(
                                         "record_keydate1",
                                         "record_keydate2",
                                         "cost_total_net",
                                         "yearstay"
                                       )) {
  test_flags <- data %>%
    dplyr::group_by(.data$recid) %>%
    dplyr::mutate(n_records = 1L) %>%
    # use functions to create HB and partnership flags
    create_demog_test_flags() %>%
    create_hb_test_flags(.data$hbtreatcode) %>%
    create_hb_cost_test_flags(.data$hbtreatcode, .data$cost_total_net) %>%
    create_hscp_test_flags(.data$hscp2018) %>%
    # Flags to count stay types
    dplyr::mutate(
      cij_elective = dplyr::if_else(.data[["cij_pattype"]] == "Elective", 1L, 0L),
      cij_non_elective = dplyr::if_else(.data[["cij_pattype"]] == "Non-Elective", 1L, 0L),
      cij_maternity = dplyr::if_else(.data[["cij_pattype"]] == "Maternity", 1L, 0L),
      cij_other = dplyr::if_else(.data[["cij_pattype"]] == "Other", 1L, 0L)
    )

  test_flags <- test_flags %>%
    # keep variables for comparison
    dplyr::select("n_records":dplyr::last_col()) %>%
    # use function to sum new test flags
    calculate_measures(measure = "sum", group_by = "recid")

  all_measures <- data %>%
    dplyr::group_by(.data$recid) %>%
    calculate_measures(
      vars = {{ sum_mean_vars }},
      measure = "all",
      group_by = "recid"
    )

  min_max <- data %>%
    dplyr::group_by(.data$recid) %>%
    calculate_measures(
      vars = {{ max_min_vars }},
      measure = "min-max",
      group_by = "recid"
    )

  join_output <- list(test_flags, all_measures, min_max) %>%
    purrr::reduce(dplyr::full_join, by = c("recid", "measure", "value"))

  return(join_output)
}

#' Source Extract Tests
#'
#' @description Produce a LTCs test counting total number of each LTC flag
#' with distinct anon_chi.
#' @param old_data old episode file data
#' @inherit process_tests_episode_file
#' @return a dataframe with a count of total numbers of
#' LTCs flag.
#'
#' @family extract test functions
produce_episode_file_ltc_tests <- function(data,
                                           old_data = slfhelper::read_slf_episode(year, col_select = dplyr::all_of(ltc_col2)),
                                           year) {
  ltc_col <- c(slfhelper::ltc_vars, paste0(slfhelper::ltc_vars, "_date"))
  ltc_col2 <- c("anon_chi", ltc_col)

  old_data <- old_data %>%
    dplyr::select(dplyr::all_of(ltc_col2)) %>%
    dplyr::distinct()

  new_data <- data %>%
    dplyr::select(dplyr::all_of(ltc_col2)) %>%
    dplyr::distinct()

  comparison <- produce_test_comparison(
    old_data = produce_source_ltc_tests(old_data),
    new_data = produce_source_ltc_tests(new_data)
  )

  return(comparison)
}
