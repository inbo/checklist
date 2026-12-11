library(mockery)

# Build a fake response as returned by `curl::curl_fetch_memory()`.
fake_response <- function(status, content = "{}") {
  list(status_code = status, content = charToRaw(content))
}

test_that("github_owner_type() parses the account type", {
  skip_if_not_installed("curl")
  token <- list(password = "secret")
  stub(
    github_owner_type,
    "curl::curl_fetch_memory",
    mock(
      fake_response(200, "{\"login\":\"inbo\",\"type\" : \"Organization\"}"),
      fake_response(200, "{\"login\":\"someone\",\"type\":\"User\"}"),
      fake_response(200, "{\"login\":\"someone\"}"),
      fake_response(404, "{\"message\":\"Not Found\"}")
    )
  )
  expect_identical(github_owner_type("inbo", token), "Organization")
  expect_identical(github_owner_type("someone", token), "User")
  # A response without `type` or a failed request yields `NA`.
  expect_identical(github_owner_type("someone", token), NA_character_)
  expect_identical(github_owner_type("missing", token), NA_character_)
})
