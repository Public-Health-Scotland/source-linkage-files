################################################################################
# Name of file - format_byoc_episode_tests.R
#
# Original Authors - Lucy Binsted
# Original Date - December 2026
# Written/run on - R Posit
# Version of R - 4.5.3
#
# Description:
#     This script downloads and stacked episode tests from Denodo and saves
#     them as an Excel file with additional formatting.
#     During an update, it should be run after the episode file has been processed
#     and before the individual file is scheduled to be processed.
#     Tests are saved here: "\\stats\hscdiip\SLF_Extracts\Tests"
################################################################################

# Update run_id to the
phs_run_id <- "insert_run_id_here"

# Install the package
devtools::load_all()

# Format tests
format_stacked_tests(
  test_type = "episode",
  run_id = convert_run_id(phs_run_id, "phs_run_id")
)
