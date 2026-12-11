library(mockery)

fake_response <- function(status, content = "{}") {
  list(status_code = status, content = charToRaw(content))
}

test_that("create_github_repo() validates and skips", {
  skip_if_not_installed("curl")
  expect_error(create_github_repo(1), "must be a character")
  expect_error(create_github_repo(c("a", "b")), "must be of length 1")
  expect_error(create_github_repo(NA_character_), "must not be `NA`")
  expect_message(
    expect_true(create_github_repo("https://gitlab.com/inbo/test.git")),
    "Not a GitHub repository"
  )
  stub(create_github_repo, "get_token", NULL)
  expect_message(
    expect_true(create_github_repo("https://github.com/inbo/test.git")),
    "No GitHub token"
  )
})

test_that("create_github_repo() uses the correct endpoint", {
  skip_if_not_installed("curl")
  token <- list(password = "secret")
  stub(create_github_repo, "get_token", token)
  stub(create_github_repo, "github_owner_type", mock("User", "Organization"))
  fetch <- mock(fake_response(201), fake_response(201))
  stub(create_github_repo, "curl::curl_fetch_memory", fetch)
  expect_message(
    create_github_repo("https://github.com/someone/test.git"),
    "Repository created"
  )
  expect_message(
    create_github_repo("https://github.com/inbo/test.git"),
    "Repository created"
  )
  # Personal accounts use `/user/repos`, organisations `/orgs/owner/repos`.
  expect_identical(
    mock_args(fetch)[[1]][[1]],
    "https://api.github.com/user/repos"
  )
  expect_identical(
    mock_args(fetch)[[2]][[1]],
    "https://api.github.com/orgs/inbo/repos"
  )
})

test_that("create_github_repo() warns on a failed request", {
  skip_if_not_installed("curl")
  stub(create_github_repo, "get_token", list(password = "secret"))
  stub(create_github_repo, "github_owner_type", "Organization")
  stub(
    create_github_repo,
    "curl::curl_fetch_memory",
    fake_response(422, "{\"message\":\"name already exists\"}")
  )
  expect_warning(
    expect_null(create_github_repo("https://github.com/inbo/test.git")),
    "name already exists"
  )
})
