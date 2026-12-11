#' @importFrom citeme path_ org_list
select_lintr_file <- function(x) {
  if (!is_repository(x)) {
    return(local_or_default_lintr(x))
  }
  org <- org_list$new()$read(x)
  if (
    length(org$get_git) == 0 || !grepl("^https://", org$get_git, perl = TRUE)
  ) {
    return(local_or_default_lintr(x))
  }
  if (org$get_git == "https://github.com/inbo") {
    return(system.file("lintr", package = "checklist"))
  }
  R_user_dir("citeme", "config") |>
    path_(
      tolower(org$get_git) |>
        gsub(pattern = "https://", replacement = ""),
      ".lintr"
    ) -> linter_file
  ifelse(file_test("-f", linter_file), linter_file, local_or_default_lintr(x))
}
