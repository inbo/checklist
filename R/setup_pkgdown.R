#' @importFrom citeme path_
setup_pkgdown <- function(x = ".", org, lang) {
  x <- read_checklist(x = x)
  stopifnot("setup_pkgdown() is only relevant for packages" = x$package)

  authors <- org$get_pkgdown(lang = lang)
  path_("package_template", "_pkgdown.yml") |>
    system.file(package = "checklist") |>
    readLines() |>
    c("authors:"[nchar(authors) > 0], authors, githubpages_url(x$get_path)) |>
    writeLines(path_(x$get_path, "_pkgdown.yml"))
  git_add("_pkgdown.yml", repo = x$get_path)
  message(
    "`_pkgdown.yml` was set to the `checklist` default. ",
    "Evaluate the file and adapt it to your needs."
  )

  gsub(pattern = "https://", replacement = "", org$get_git) |>
    tolower() -> config_name
  config_folder <- R_user_dir("citeme", "config")

  css_source <- path_(config_folder, config_name, "pkgdown.css")
  if (file_test("-f", css_source)) {
    target <- path_(x$get_path, "pkgdown")
    dir.create(target, recursive = TRUE, showWarnings = FALSE)
    file.copy(css_source, to = path_(target, "extra.css"), overwrite = TRUE)
    git_add("pkgdown/extra.css", repo = x$get_path)
  }
  path_(config_folder, config_name, "pkgdown") -> config_path
  if (!file_test("-d", config_path)) {
    return(invisible(NULL))
  }

  target <- path_(x$get_path, "man", "figures")
  dir.create(target, recursive = TRUE, showWarnings = FALSE)
  to_do <- list.files(config_path, full.names = TRUE)
  file.copy(to_do, to = path_(target, basename(to_do)), overwrite = TRUE)
  path_("man", "figures") |>
    git_add(repo = x$get_path)
  return(invisible(NULL))
}

#' @importFrom citeme ssh_http
githubpages_url <- function(path) {
  if (!is_repository(path)) {
    return(character(0))
  }
  remotes <- git_remote_list(path)
  url <- remotes$url[remotes$name == "origin"]
  if (length(url) == 0 || !grepl("https://github.com", ssh_http(url))) {
    return(character(0))
  }
  ssh_http(url) |>
    gsub(pattern = "https://github.com/", replacement = "") |>
    sprintf(
      fmt = "\nurl: https://%s.github.io/%s",
      gsub(".*/(.*)\\.git", "\\1", url)
    )
}
