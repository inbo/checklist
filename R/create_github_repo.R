#' @importFrom citeme get_token
create_github_repo <- function(git) {
  stopifnot(
    "`git` must be a character" = is.character(git),
    "`git` must be of length 1" = length(git) == 1,
    "`git` must not be `NA`" = !is.na(git),
    "`curl` package is not installed" = requireNamespace("curl", quietly = TRUE)
  )
  grepv(pattern = "github.com", git) |>
    head(1) -> url
  if (length(url) == 0) {
    message("Not a GitHub repository")
    return(TRUE)
  }
  ssh_http(git) |>
    get_token() -> token
  if (is.null(token)) {
    message("No GitHub token provided, skipping branch protection setup")
    return(TRUE)
  }

  paste0(
    "{",
    "\"name\":\"%s\",",
    "\"private\":false,",
    "\"has_issues\":true,",
    "\"has_projects\":false,",
    "\"has_wiki\":false,",
    "\"allow_squash_merge\":false,",
    "\"allow_merge_commit\":true,",
    "\"allow_rebase_merge\":false,",
    "\"delete_branch_on_merge\":true,",
    "\"allow_auto_merge\":false",
    "}"
  ) |>
    sprintf(
      basename(git) |>
        gsub(pattern = "\\.git$", replacement = "")
    ) -> json_body
  ssh_http(git) |>
    basename() -> owner
  # Organisations and personal accounts use different endpoints.
  # `POST /user/repos` always creates the repository under the account that
  # owns the token, so we can only use it when that account is the owner.
  if (identical(github_owner_type(owner, token), "User")) {
    "https://api.github.com/user/repos" -> api_url
  } else {
    sprintf("https://api.github.com/orgs/%s/repos", owner) -> api_url
  }
  github_handle(token, method = "POST", body = json_body) -> h
  curl::curl_fetch_memory(api_url, handle = h) -> response
  if (response$status_code %in% c(200, 201)) {
    message("Success! Repository created.")
    return(invisible(NULL))
  }
  paste(
    "Failed to create the repository.",
    "API request failed with status: %s",
    "Error details:",
    "%s",
    sep = "\n"
  ) |>
    sprintf(response$status_code, rawToChar(response$content)) |>
    warning(immediate. = TRUE, call. = FALSE)
  return(invisible(NULL))
}
