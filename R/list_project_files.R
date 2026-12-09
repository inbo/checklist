#' @importFrom citeme path_
#' @importFrom gert git_ls
list_project_files <- function(path) {
  if (is_repository(path) && nrow(git_ls(repo = path)) > 0) {
    files <- git_ls(repo = path)$path
    # `git_ls()` lists the files in the git index.
    # Files deleted in the working tree but not yet committed are still in the
    # index.
    # Ignore them because they can't be read.
    files <- files[file.exists(path_(path, files))]
    dirs <- unique(unlist(lapply(files, extract_dirs)))
  } else {
    dirs <- list.dirs(path, recursive = TRUE, full.names = FALSE)
    files <- list.files(path, recursive = TRUE, all.files = TRUE)
  }
  files <- files[!vapply(path_(path, files), is_symlink, logical(1))]
  return(list(files = files, dirs = dirs))
}
