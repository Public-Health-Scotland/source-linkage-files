#' Get Snapshots
#'
#' @description Helper function to create a text string that is used in dplyr::sdl()
#' to pull the requested snapshots from the snapshot tables.
#'
#' @param type Dataset type code
#'
#' @return A string to be used within dplyr::sdl() to read snapshot data.
#'
#' @export
snapshot <- function(type){

  snapshot_ids <- Sys.getenv("snapshot_ids")

  if (!nzchar(snapshot_ids)) {
    stop("Environment variable `snapshot_ids` is not set.")
  }

  sdl_name <- get_sdl_names(type, "snapshot")

  glue::glue(
    "SELECT * ",
    "FROM sdl.{sdl_name} ",
    "WHERE snapshot_selection = ({snapshot_ids})"
  )
}
