library(mockery)

fake_response <- function(status, content = "{}") {
  list(status_code = status, content = charToRaw(content))
}

test_that("setup_branch_protection() validates and skips", {
  skip_if_not_installed("curl")
  git <- "https://github.com/inbo/test.git"
  expect_error(setup_branch_protection(1), "must be a character")
  expect_error(setup_branch_protection(git, package = 1), "must be a logical")
  expect_error(setup_branch_protection(git, package = NA), "must not be `NA`")
  expect_message(
    expect_true(setup_branch_protection("https://gitlab.com/inbo/test.git")),
    "Not a GitHub repository"
  )
  stub(setup_branch_protection, "get_token", NULL)
  expect_message(expect_true(setup_branch_protection(git)), "No GitHub token")
})

test_that("setup_branch_protection() creates a new ruleset", {
  skip_if_not_installed("curl")
  stub(setup_branch_protection, "get_token", list(password = "secret"))
  stub(setup_branch_protection, "github_owner_type", "Organization")
  handle <- mock("handle", "handle")
  stub(setup_branch_protection, "github_handle", handle)
  fetch <- mock(fake_response(200, "[]"), fake_response(201))
  stub(setup_branch_protection, "curl::curl_fetch_memory", fetch)
  expect_message(
    expect_true(setup_branch_protection("https://github.com/inbo/test.git")),
    "Ruleset activated"
  )
  expect_identical(
    mock_args(fetch)[[2]]$url,
    "https://api.github.com/repos/inbo/test/rulesets"
  )
  # Organisations require one approving review and all package checks.
  body <- mock_args(handle)[[2]]$body
  expect_match(body, "\"required_approving_review_count\": 1", fixed = TRUE)
  expect_match(body, "R devel on Ubuntu", fixed = TRUE)
  expect_identical(mock_args(handle)[[2]]$method, "POST")
})

test_that("setup_branch_protection() updates an existing ruleset", {
  skip_if_not_installed("curl")
  stub(setup_branch_protection, "get_token", list(password = "secret"))
  stub(setup_branch_protection, "github_owner_type", "User")
  handle <- mock("handle", "handle")
  stub(setup_branch_protection, "github_handle", handle)
  listed <- "[{\"id\":99,\"name\":\"Default Branch Protection Ruleset\"}]"
  fetch <- mock(fake_response(200, listed), fake_response(200))
  stub(setup_branch_protection, "curl::curl_fetch_memory", fetch)
  expect_message(
    expect_true(
      setup_branch_protection(
        "https://github.com/someone/test.git",
        package = FALSE
      )
    ),
    "Ruleset updated"
  )
  expect_identical(
    mock_args(fetch)[[2]]$url,
    "https://api.github.com/repos/someone/test/rulesets/99"
  )
  # Personal accounts don't require reviews; projects only `check-project`.
  body <- mock_args(handle)[[2]]$body
  expect_match(body, "\"required_approving_review_count\": 0", fixed = TRUE)
  expect_match(body, "check-project", fixed = TRUE)
  expect_no_match(body, "check-package", fixed = TRUE)
  expect_identical(mock_args(handle)[[2]]$method, "PUT")
})

test_that("setup_branch_protection() warns on failed requests", {
  skip_if_not_installed("curl")
  git <- "https://github.com/inbo/test.git"
  stub(setup_branch_protection, "get_token", list(password = "secret"))
  stub(setup_branch_protection, "github_owner_type", "Organization")
  stub(
    setup_branch_protection,
    "curl::curl_fetch_memory",
    mock(
      fake_response(403, "list forbidden"),
      fake_response(200, "[]"),
      fake_response(422, "invalid ruleset")
    )
  )
  expect_warning(
    expect_null(setup_branch_protection(git)),
    "list forbidden"
  )
  expect_warning(
    expect_null(setup_branch_protection(git)),
    "invalid ruleset"
  )
})
