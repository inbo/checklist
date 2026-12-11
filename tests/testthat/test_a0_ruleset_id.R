test_that("ruleset_id() finds the id of a named ruleset", {
  json <- paste0(
    "[{\"id\":42,\"name\":\"Other\",\"node_id\":\"abc\"},",
    "{\"id\":1234,\"name\":\"Default Branch Protection Ruleset\",",
    "\"node_id\":\"def\"}]"
  )
  expect_identical(
    ruleset_id(json, name = "Default Branch Protection Ruleset"),
    "1234"
  )
  expect_identical(ruleset_id(json, name = "Other"), "42")
  # A name which is absent returns `NULL`.
  expect_null(ruleset_id(json, name = "Missing"))
  # An empty list of rulesets returns `NULL`.
  expect_null(ruleset_id("[]", name = "Other"))
})

test_that("github_handle() returns a curl handle", {
  skip_if_not_installed("curl")
  token <- list(password = "secret")
  expect_s3_class(github_handle(token), "curl_handle")
  expect_s3_class(
    github_handle(token, method = "POST", body = "{\"a\":1}"),
    "curl_handle"
  )
})
