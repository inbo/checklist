#' Protect the default branch on GitHub
#'
#' Creates or updates a ruleset protecting the default branch of a GitHub
#' repository.
#' The GitHub token is retrieved with `citeme::get_token()`.
#' The function skips the setup with a message when the repository is not on
#' GitHub or when no token is available.
#'
#' @param git the url of the repo.
#' @param package logical, whether the repo is a package or not.
#' If `TRUE`, the default branch protection ruleset will be set for packages,
#' otherwise for projects.
#' When the ruleset already exists, it is updated instead of created.
#' @return `TRUE` in case not a GitHub repository, or if the ruleset was
#' successfully activated.
#' @export
#' @examples
#' \dontrun{
#'   setup_branch_protection("https://github.com/owner/repo")
#' }
#' @family setup
#' @importFrom citeme get_token
setup_branch_protection <- function(git, package = TRUE) {
  stopifnot(
    "`git` must be a character" = is.character(git),
    "`git` must be of length 1" = length(git) == 1,
    "`git` must not be `NA`" = !is.na(git),
    "`curl` package is not installed" = requireNamespace(
      "curl",
      quietly = TRUE
    ),
    "`package` must be a logical" = is.logical(package),
    "`package` must be of length 1" = length(package) == 1,
    "`package` must not be `NA`" = !is.na(package)
  )
  grepv(pattern = "github.com", git) |>
    head(1) -> url
  if (length(url) == 0) {
    message("Not a GitHub repository, skipping branch protection setup")
    return(TRUE)
  }
  ssh_http(git) |>
    get_token() -> token
  if (is.null(token)) {
    message("No GitHub token provided, skipping branch protection setup")
    return(TRUE)
  }

  # The name must match the one used when looking up an existing ruleset.
  "Default Branch Protection Ruleset" -> ruleset_name

  # A personal account usually has a single maintainer who cannot approve
  # their own pull requests.
  # Requiring a review would then block every merge, so we only require
  # reviews for organisation accounts.
  ssh_http(git) |>
    basename() -> owner
  !identical(github_owner_type(owner, token), "User") -> require_review
  tolower(as.character(require_review)) -> review_flag

  # Build the required status checks as a vector and join them afterwards.
  # This avoids a trailing comma after the last element, which makes the JSON
  # invalid and results in a 400 "Problems parsing JSON" error.
  if (package) {
    c(
      "check-package",
      "codecov/patch",
      "codecov/project",
      "R release on Windows",
      "R release on macOS",
      "R devel on Ubuntu",
      "R oldrel on Ubuntu"
    ) -> checks
  } else {
    "check-project" -> checks
  }
  sprintf("          { \"context\": \"%s\" }", checks) |>
    paste(collapse = ",\n") -> status_checks

  c(
    "{",
    sprintf("  \"name\": \"%s\",", ruleset_name),
    "  \"target\": \"branch\",",
    " \"enforcement\": \"active\",",
    "  \"conditions\": {",
    "    \"ref_name\": {",
    "      \"include\": [\"~DEFAULT_BRANCH\"],",
    "      \"exclude\": []",
    "    }",
    "  },",
    "  \"rules\": [",
    "    { \"type\": \"deletion\" },",
    "    { \"type\": \"non_fast_forward\" },",
    "    {",
    "      \"type\": \"pull_request\",",
    "      \"parameters\": {",
    "        \"dismiss_stale_reviews_on_push\": false,",
    sprintf("        \"require_code_owner_review\": %s,", review_flag),
    sprintf("        \"require_last_push_approval\": %s,", review_flag),
    sprintf(
      "        \"required_approving_review_count\": %i,",
      as.integer(require_review)
    ),
    "        \"required_review_thread_resolution\": false",
    "      }",
    "    },",
    "    {",
    "      \"type\": \"required_status_checks\",",
    "      \"parameters\": {",
    "        \"strict_required_status_checks_policy\": true,",
    "        \"do_not_enforce_on_create\": true,",
    "        \"required_status_checks\": [",
    status_checks,
    "        ]",
    "      }",
    "    }",
    "  ]",
    "}"
  ) |>
    paste(collapse = "\n") -> json_body

  sprintf(
    "https://api.github.com/repos/%s/%s/rulesets",
    owner,
    basename(git) |>
      gsub(pattern = "\\.git$", replacement = "")
  ) -> api_url

  # Look up an existing ruleset first.
  # Creating a ruleset with an existing name fails with a 422 status.
  github_handle(token) |>
    curl::curl_fetch_memory(url = api_url) -> listed
  if (!listed$status_code %in% c(200, 201)) {
    paste(
      "Failed to list the existing rulesets.",
      "API request failed with status: %s",
      "Error details:",
      "%s",
      sep = "\n"
    ) |>
      sprintf(listed$status_code, rawToChar(listed$content)) |>
      warning(immediate. = TRUE, call. = FALSE)
    return(invisible(NULL))
  }
  rawToChar(listed$content) |>
    ruleset_id(name = ruleset_name) -> id

  if (is.null(id)) {
    "POST" -> method
    api_url -> target_url
    "Success! Ruleset activated." -> success_message
  } else {
    "PUT" -> method
    paste(api_url, id, sep = "/") -> target_url
    "Success! Ruleset updated." -> success_message
  }

  github_handle(token, method = method, body = json_body) |>
    curl::curl_fetch_memory(url = target_url) -> response

  if (response$status_code %in% c(200, 201)) {
    message(success_message)
    return(TRUE)
  }

  paste(
    "Failed to set the branch protection.",
    "API request failed with status: %s",
    "Error details:",
    "%s",
    sep = "\n"
  ) |>
    sprintf(response$status_code, rawToChar(response$content)) |>
    warning(immediate. = TRUE, call. = FALSE)
  return(invisible(NULL))
}
