local_or_default_lintr <- function(x) {
  if (file_test("-f", path_(x, ".lintr"))) {
    return(path_(x, ".lintr"))
  }
  system.file("lintr", package = "checklist")
}
