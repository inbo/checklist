#' @importFrom citeme ask_yes_no individual2badge select_individual
#' @importFrom citeme select_rightsholder_funder
project_maintainer <- function(org, lang) {
  message("Please select the corresponding author")
  select_individual(lang = lang, org = org) |>
    individual2badge(role = c("aut", "cre")) -> author
  while (isTRUE(ask_yes_no("add another author?", default = FALSE))) {
    select_individual(lang = lang, org = org) |>
      individual2badge(role = "aut") -> extra
    attr(author, "footnote") |>
      c(attr(extra, "footnote")) -> footnote
    c(author, extra) |>
      `attr<-`(which = "footnote", value = footnote) -> author
  }

  info <- select_rightsholder_funder(org = org, type = "rightsholder")
  selected_org <- info$selection
  list("cph") |>
    rep(length(selected_org)) -> selected_role
  info <- select_rightsholder_funder(org = info$org, type = "funder")
  matched <- selected_org == info$selection
  for (i in which(matched)) {
    selected_role[[i]] <- c(selected_role[[i]], "fnd")
  }
  extra <- info$selection[!info$selection %in% selected_org]
  selected_org <- c(selected_org, extra)
  selected_role <- c(selected_role, rep(list("fnd"), length(extra)))
  info <- select_rightsholder_funder(org = info$org, type = "publisher")
  matched <- selected_org == info$selection
  for (i in which(matched)) {
    selected_role[[i]] <- c(selected_role[[i]], "pbl")
  }
  extra <- info$selection[!info$selection %in% selected_org]
  selected_org <- c(selected_org, extra)
  selected_role <- c(selected_role, rep(list("pbl"), length(extra)))
  org <- info$org
  vapply(
    which(!is.na(selected_org)),
    FUN = function(x) {
      list(org$get_person(
        selected_org[x],
        role = selected_role[[x]],
        lang = lang
      ))
    },
    FUN.VALUE = vector("list", 1)
  ) |>
    do.call(what = c) |>
    vapply(FUN.VALUE = vector("list", 1), FUN = function(x) {
      data.frame(
        given = x$given,
        family = "",
        orcid = "",
        affiliation = "",
        email = x$email
      ) |>
        individual2badge(role = x$role) |>
        list()
    }) -> extra
  vapply(extra, FUN.VALUE = vector(mode = "list", 1), FUN = function(x) {
    list(attr(x, "footnote"))
  }) |>
    unlist() |>
    c(attr(author, "footnote")) |>
    unique() |>
    sort() -> footnote
  list(
    authors = c(author, unlist(extra)) |>
      paste(collapse = ";\n") |>
      `attr<-`(which = "footnote", value = footnote) |>
      `attr<-`(
        which = "zenodo",
        value = org$get_zenodo_by_email(selected_org) |>
          paste(collapse = "; ")
      ),
    org = org
  )
}
