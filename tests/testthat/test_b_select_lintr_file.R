library(mockery)

# Copy of `select_lintr_file()` with a fake `org_list` R6 generator.
# `mockery::stub()` replaces objects by functions, which breaks the
# `org_list$new()` field access, so we inject the fake through a child
# environment instead.
# `org_list$new()$read(x)` returns an object with the given `get_git` value,
# avoiding any download of organisation settings.
fake_select_lintr_file <- function(git, user_dir = tempfile("user_dir")) {
  f <- select_lintr_file
  environment(f) <- list2env(
    list(
      org_list = list(
        new = function() list(read = function(x) list(get_git = git))
      ),
      # Inline equivalent of `mock_r_user_dir()` from `setup.R`.
      # `lintr` can't see helpers defined in `setup.R` from inside a function.
      R_user_dir = function(package, which = "config") {
        path_(user_dir, which)
      }
    ),
    parent = environment(select_lintr_file)
  )
  return(f)
}

test_that("select_lintr_file() falls back outside a git repository", {
  path <- tempfile("lintr_")
  dir.create(path)
  defer(unlink(path, recursive = TRUE))
  default <- system.file("lintr", package = "checklist")
  expect_identical(select_lintr_file(path), default)
  # A local `.lintr` takes precedence over the default.
  writeLines("linters: NULL", path_(path, ".lintr"))
  expect_identical(select_lintr_file(path), path_(path, ".lintr"))
})

test_that("select_lintr_file() picks the file based on the organisation", {
  path <- tempfile("lintr_")
  dir.create(path)
  defer(unlink(path, recursive = TRUE))
  gert::git_init(path = path)
  default <- system.file("lintr", package = "checklist")

  # No git url or a non-https url falls back to the default.
  expect_identical(fake_select_lintr_file(character(0))(path), default)
  expect_identical(fake_select_lintr_file("git@github.com:inbo")(path), default)

  # INBO uses the lintr file shipped with the package.
  expect_identical(
    fake_select_lintr_file("https://github.com/inbo")(path),
    default
  )

  # Other organisations use their cached `.lintr` when available.
  user_dir <- tempfile("user_dir")
  defer(unlink(user_dir, recursive = TRUE))
  f <- fake_select_lintr_file("https://gitlab.com/ThierryO", user_dir)
  expect_identical(f(path), default)
  org_lintr <- path_(user_dir, "config", "gitlab.com", "thierryo", ".lintr")
  dir.create(dirname(org_lintr), recursive = TRUE)
  writeLines("linters: NULL", org_lintr)
  expect_identical(f(path), org_lintr)
})
