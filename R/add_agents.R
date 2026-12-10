#' Add AI agents
#' @inheritParams read_checklist
#' @export
#' @return Invisible `NULL`, called for its side effects.
#' @examples
#' \dontrun{
#'   add_agents(tempdir())
#' }
#' @importFrom citeme path_
#' @family both
add_agents <- function(x) {
  x <- read_checklist(x)
  if (!x$package) {
    warnings("Agents are currently only available for packages. Skipping.")
    return(invisible(NULL))
  }
  path <- x$get_path

  path_(path, ".github", "agents") |>
    dir.create(recursive = TRUE, showWarnings = FALSE)
  insert_file(
    repo = path,
    filename = "checklist_agent.md",
    template = "agents",
    target = path_(".github", "agents")
  )
  insert_file(
    repo = path,
    filename = "docs_agent.md",
    template = "agents",
    target = path_(".github", "agents")
  )
  insert_file(
    repo = path,
    filename = "package_code_agent.md",
    template = "agents",
    target = path_(".github", "agents")
  )
  insert_file(
    repo = path,
    filename = "test_agent.md",
    template = "agents",
    target = path_(".github", "agents")
  )
  return(invisible(NULL))
}
