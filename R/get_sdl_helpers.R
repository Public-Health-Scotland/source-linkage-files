#' Get sdl view name for data - either from source, snapshot or processed.
#'
#' @description Returns the Denodo SDL table name for the extract
#' corresponding to a given dataset type.
#'
#' @param dataset Character. Dataset id (e.g. "acute", "ae", etc.)
#' @param version Character. Version (e.g. "snapshot", "source", "processed")
#'
#' @return Character string of SDL table name
#'
#' @export
#' @family file path functions
get_sdl_names <- function(dataset, version) {
  sdl_names <- tibble::tribble(
    ~type, ~source, ~snapshot, ~processed,
    # Acute - 01B
    "acute", "sdl_acute_source", "sdl_acute_snapshot", "sdl_acute_processed",
    "acute_cup", "sdl_acute_cup_source", "sdl_acute_cup_snapshot", NA_character_,

    # A&E - AE2
    "ae", "sdl_ae2_episode_level_source", "sdl_ae2_episode_level_snapshot", "sdl_ae_processed",
    "ae_cup", "sdl_ae_ucd_cup_source", "sdl_ae_ucd_cup_snapshot", NA_character_,

    # Costs
    # Care home - CH
    "ch_cost", "sdl_carehomecostopendata_source", NA_character_, "sdl_ch_cost_lookup_processed",
    # District Nursing - DN
    "dn_cost", "sdl_dn_cost_lookup_source", NA_character_, "sdl_dn_cost_lookup_processed",
    # Home Care - HC
    "hc_cost", "sdl_hc_cost_lookup_source", NA_character_, NA_character_,
    "ooh_costs", "sdl_ooh_cost_lookup_source", NA_character_, NA_character_,

    # Community Mental Health - CMH
    "cmh", "sdl_cmh_source", NA_character_, "sdl_cmh_processed",

    # Deaths
    # CHI deaths
    "chi_deaths", "sdl_chi_deaths_source", "sdl_chi_deaths_snapshot", "sdl_chi_deaths_processed",
    # All years deaths
    "combined_deaths", NA_character_, NA_character_, "sdl_combined_deaths_processed",
    # NRS deaths
    "nrs_deaths", "sdl_nrs_deaths_source", "sdl_nrs_deaths_snapshot", "sdl_nrs_deaths_processed",

    # Delayed discharges - DD
    "dd", "sdl_dd_source", NA_character_, "sdl_dd_processed",

    # District nursing - DN
    "dn", "sdl_dn_source", NA_character_, "sdl_dn_processed",
    "dn_contacts", "sdl_dn_contacts_source", NA_character_, NA_character_,

    # GP Practice
    "gp_geo_labels", "sdl_geography_labels_source", NA_character_, NA_character_,
    "gp_cluster", "sdl_gpprac_cluster_source", NA_character_, NA_character_,
    "gp_ref", "sdl_gpprac_ref_source", NA_character_, NA_character_,

    # GP out of hours - GP OOH
    # Cup extract
    "gp_ooh_cup", "sdl_gp_ooh_cup_source", "sdl_gp_ooh_cup_snapshot", NA_character_,
    # GP OOH service extract
    "gp_ooh_consultation", "sdl_gp_ooh_consultation_source", "sdl_gp_ooh_consultation_snapshot", NA_character_,
    "gp_ooh_diagnosis", "sdl_gp_ooh_diagnosis_source", "sdl_gp_ooh_diagnosis_snapshot", NA_character_,
    "gp_ooh_outcome", "sdl_gp_ooh_outcome_source", "sdl_gp_ooh_outcome_snapshot", NA_character_,
    # All GP OOH - processed
    "gp_ooh", NA_character_, NA_character_, "sdl_gp_ooh_processed",

    # Lookups
    # Care Home lookups
    "ch_name", "sdl_ch_name_lookup_source", NA_character_, NA_character_,
    "uk_pc", "sdl_uk_postcode_list_source",  NA_character_, NA_character_,
    # Geography lookups
    "la_lookup", "sdl_laopendatalookup_source", NA_character_, NA_character_,
    "dz_pop", "sdl_datazone_population_source", NA_character_, NA_character_,
    "hscp_localities", "sdl_hscp_localities_source", NA_character_, NA_character_,
    "hscp_pop", "sdl_hscp_population_source", NA_character_, NA_character_,
    "simd", "sdl_simd_source", NA_character_, NA_character_,
    "spd", "sdl_spd_source", NA_character_, NA_character_,
    # GP OOH lookup
    "readcode", "sdl_read_code_lookup_source", NA_character_, NA_character_,
    # SLF lookups
    "slf_pc_lookup", NA_character_, NA_character_, "sdl_postcode_lookup_processed",
    "slf_gpprac_lookup", NA_character_, NA_character_, "sdl_gpprac_lookup_processed",

    # Homelessness - HL1
    "homelessness", "sdl_homelessness_source", "sdl_homelessness_snapshot", "sdl_homelessness_processed",
    "homelessness_completeness", "sdl_homelessness_completeness_source", NA_character_, "sdl_homelessness_completeness_processed",

    # High Health Gain - HHG
    "hhg", "sdl_hhg_source", NA_character_, NA_character_,

    # Long term conditions - LTCs
    "ltc", "sdl_long_term_condition_source", "sdl_long_term_condition_snapshot", "sdl_ltc_processed",

    # Maternity - 02B
    "maternity", "sdl_maternity_episode_source", "sdl_maternity_episode_snapshot", "sdl_maternity_processed",

    # Mental health - 04B
    "mh", "sdl_mental_health_episode_source", "sdl_mental_health_episode_snapshot", "sdl_mh_processed",

    # Non-Service Users - NSU
    "nsu", "sdl_nsu_source", NA_character_, NA_character_,

    # Outpatients - 00B
    "outpatients", "sdl_outpatients_source", NA_character_, "sdl_outpatients_processed",

    # Prescribing - PIS
    "pis", "sdl_pis_source", NA_character_, "sdl_pis_processed",
    "pis_static", "sdl_pis_static", NA_character_, NA_character_,

    # Social care - ALL views
    "sc_demog", "sdl_sc_demographic_source", NA_character_, "sdl_demographics_processed",
    "sc_client_fy", "sdl_sc_client_fy_source", NA_character_, NA_character_,
    "sc_client_qtr", "sdl_sc_client_qtr_source", NA_character_, NA_character_,
    "sc_at_all", "sdl_sc_alarmtelecare_source", NA_character_, "sdl_sc_at_processed",
    "sc_ch_all", "sdl_sc_carehome_source", NA_character_, "sdl_sc_ch_processed",
    "sc_hc_all", "sdl_sc_homecare_source", NA_character_, "sdl_sc_at_processed",
    "sc_sds_all", "sdl_sc_sds_source", NA_character_, "sdl_sc_at_processed",

    # Social care - FY views
    "sc_client_processed", NA_character_, NA_character_, "sdl_client_fy_processed",
    "sc_at_fy", NA_character_, NA_character_, "sdl_sc_at_fy_processed",
    "sc_ch_fy", NA_character_, NA_character_, "sdl_sc_ch_fy_processed",
    "sc_hc_fy", NA_character_, NA_character_, "sdl_sc_hc_fy_processed",
    "sc_sds_fy", NA_character_, NA_character_, "sdl_sc_sds_fy_processed",

    # SPARRA
    "sparra", "sdl_sparra_source", NA_character_, NA_character_,
    "sparra_static", "sdl_sparra_static", NA_character_, NA_character_
  )

  result <- sdl_names %>%
    dplyr::filter(type == dataset) %>%
    dplyr::pull(dplyr::all_of(version))

  if (length(result) == 0) {
    stop("Unknown dataset type: ", dataset)
  }

  if (is.na(result)) {
    stop(
      "Version '", version,
      "' is not available for dataset '", dataset, "'."
    )
  }

  return(result)
}


#' Get SDL Processed Data for episode file
#'
#' @description A switchboard function that retrieves processed datasets. If `BYOC_MODE`
#' is TRUE, it collects data from Denodo. Otherwise, it sources data locally.
#'
#' @param year Financial year.
#' @param type Name of dataset (e.g. "acute").
#' @param denodo_connect A Denodo connection object.
#' @param BYOC_MODE Logical. TRUE or FALSE.
#' @param run_id run_id from BYOC control sheet
#'
#' @return data
#'
#' @export
#' @family file path functions
get_sdl_processed_data <- function(
    year,
    type,
    BYOC_MODE,
    run_id = NULL,
    denodo_connect = get_denodo_connection(BYOC_MODE = FALSE)
) {
  log_slf_event(stage = "read", status = "start", type = type, year = year)

  year <- check_year_format(year)

  if (isFALSE(BYOC_MODE)) {
    if (type == "ltc") {
      data <- read_file(get_ltcs_path(year, BYOC_MODE = BYOC_MODE))
    } else if (type == "slf_pc_lookup") {
      data <- read_file(get_slf_postcode_path(BYOC_MODE = BYOC_MODE))
    } else if (type == "slf_gpprac_lookup") {
      data <- read_file(
        get_slf_gpprac_path(BYOC_MODE = BYOC_MODE),
        col_select = c("gpprac", "cluster", "hbpraccode")
      )
    } else if (type == "sc_client") {
      data <- read_file(
        get_sc_client_lookup_path(year, BYOC_MODE = BYOC_MODE)
      )
    } else if (type == "combined_deaths") {
      data <- read_file(
        get_combined_slf_deaths_lookup_path(
          year,
          BYOC_MODE = BYOC_MODE
        )
      )
    } else {
      data <- read_file(
        get_source_extract_path(
          year,
          type,
          BYOC_MODE = BYOC_MODE
        )
      )
    }
  } else {
    if (is.null(run_id)) {
      rlang::abort("`run_id` must be supplied when `BYOC_MODE = TRUE`.")
    }

    on.exit(
      try(DBI::dbDisconnect(denodo_connect), silent = TRUE),
      add = TRUE
    )

    if (type == "pis") {
      data <- dplyr::tbl(
        denodo_connect,
        dbplyr::in_schema("sdl", "sdl_pis_processed")
      ) %>%
        dplyr::collect()
    } else {
      data <- dplyr::tbl(
        denodo_connect,
        dbplyr::in_schema(
          "sdl",
          get_sdl_names(
            dataset = type,
            version = "processed"
          )
        )
      ) %>%
        dplyr::collect() %>%
        dplyr::filter(.data$run_id == .env$run_id) %>%
        dplyr::mutate(
          dplyr::across(
            where(~ inherits(.x, "integer64")),
            as.double
          )
        )
    }
  }

  return(data)
}

