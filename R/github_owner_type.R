#' Determine the type of a GitHub account
#'
#' Internal helper that queries the GitHub API to find out whether an account
#' is a personal user account or an organisation account.
#' Several API endpoints and sensible defaults differ between both types.
#' @param owner the name of the GitHub account.
#' @param token the GitHub token as returned by `citeme::get_token()`.
#' @return `"User"`, `"Organization"` or `NA` when the type could not be
#' determined.
#' @noRd
github_owner_type <- function(owner, token) {
  github_handle(token) |>
    curl::curl_fetch_memory(
      url = sprintf("https://api.github.com/users/%s", owner)
    ) -> response
  if (response$status_code != 200) {
    return(NA_character_)
  }
  # Extract the `type` field without adding a JSON parser dependency.
  rawToChar(response$content) -> content
  regmatches(
    content,
    regexpr("\"type\"\\s*:\\s*\"[A-Za-z]+\"", content)
  ) -> type
  if (length(type) == 0) {
    return(NA_character_)
  }
  gsub(".*\"([A-Za-z]+)\"$", "\\1", type)
}
