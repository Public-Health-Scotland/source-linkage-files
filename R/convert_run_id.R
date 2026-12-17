#' Convert Run ID
#'
#' @description Convert a run ID from run_id to phs_run_id or vice versa.
#'
#' @param run_id Either the run_id or phs_run_id to convert.
#' @param run_id_type Type of run ID converting from. Either "run_id" or "phs_run_id".
#' @param BYOC_MODE BYOC_MODE for denodo connection.
#'
#' @return Converted run ID. Either run_id or phs_run_id.
#' @export
convert_run_id <- function(run_id, run_id_type, BYOC_MODE) {
  # Check run_id_type is valid
  match.arg(arg = run_id_type, choices = c("run_id", "phs_run_id"))

  # Get Metadata
  sdl_run_metadata <- dplyr::tbl(
    get_denodo_connection(BYOC_MODE = BYOC_MODE),
    dbplyr::in_schema("sdl", "sdl_run_metadata")
  ) %>%
    dplyr::collect()

  # run_id --> phs_run_id
  if (run_id_type == "run_id") {
    new_id <- sdl_run_metadata %>%
      dplyr::filter(.data$run_id == .env$run_id) %>%
      dplyr::pull(phs_run_id)

    # phs_run_id --> run_id
  } else {
    new_id <- sdl_run_metadata %>%
      dplyr::filter(.data$phs_run_id == .env$run_id) %>%
      dplyr::pull(run_id)
  }

  if (length(new_id) == 0) {
    warning(glue::glue("No matching {run_id_type} found in sdl_run_metadata. Returning original {run_id_type}."))
  } else if (length(new_id) > 1) {
    warning(glue::glue("Multiple matching {run_id_type}s found in sdl_run_metadata."))
  }
  return(new_id)
}
