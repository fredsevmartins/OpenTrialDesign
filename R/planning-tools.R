check_loss <- function(loss) {
  scalar(loss, "loss", -Inf, 1)
  if (loss < 0) fail("loss must be nonnegative")
}

add_recruitment <- function(x, loss) {
  check_loss(loss)
  if (loss == 0) return(x)
  n <- x$data$n_per_arm
  recruit <- ceiling(n / (1 - loss))
  integer_count(recruit, "recruitment per arm", 2)
  # Avoid an extra participant due to floating point division at exact ties.
  if (recruit > n && 1 - n / (recruit - 1) >= loss) recruit <- recruit - 1
  x$data$loss <- loss
  x$data$recruit_per_arm <- recruit
  x$data$recruit_total <- 2 * recruit
  x$provenance$assumptions <- c(x$provenance$assumptions,
    "Expected retention is equal across arms. Recruitment inflation cannot guarantee evaluable counts or correct missing-data bias. Power assumes the planned evaluable counts.")
  x
}

#' Plan replications for Monte Carlo precision
#'
#' Uses the normal approximation for an independent Bernoulli rejection rate.
#' The default probability maximizes variance. The requested half-width is
#' approximate and does not guarantee the width of the final exact interval.
#' @param half_width Desired approximate half-width as a fraction.
#' @param probability Assumed rejection probability strictly between zero and one.
#' @param confidence Confidence level strictly between zero and one.
#' @return Fixed number of replications per scenario, at least two.
#' @export
mc_replications <- function(half_width = .01, probability = .5, confidence = .95) {
  scalar(half_width, "half_width", 0, 1)
  scalar(probability, "probability", 0, 1)
  scalar(confidence, "confidence", 0, 1)
  z <- stats::qnorm((1 - confidence) / 2, lower.tail = FALSE)
  n <- max(2, ceiling((z / half_width)^2 * probability * (1 - probability)))
  integer_count(n, "required replications", 2)
  n
}

#' Write a self-contained R script to replay a frozen project
#'
#' Requires OpenTrialDesign and its relevant engines on the replay machine.
#' Project values are embedded as quoted JSON data. The script checks recorded
#' versions and uses the recorded random number generators in a local scope.
#' @param x A result from execute_project.
#' @param file Destination R script.
#' @return The destination invisibly.
#' @export
export_script <- function(x, file) {
  if (!inherits(x, "otd_result") || is.null(x$project))
    fail("A result with a frozen project is required")
  path <- tempfile()
  on.exit(unlink(path))
  write_project(x$project, path)
  if (!identical(unname(tools::md5sum(path)), x$provenance$project_fingerprint))
    fail("Project differs from the executed snapshot")
  # Quote each line as a string literal, including user-supplied titles.
  literal <- function(value) encodeString(as.character(value), quote = '"')
  project_lines <- literal(readLines(path, encoding = "UTF-8"))
  metadata <- list(rng = x$provenance$rng, R = x$provenance$R,
    versions = as.list(x$provenance$versions))
  meta <- literal(jsonlite::toJSON(metadata, auto_unbox = TRUE))
  writeLines(c(
    "# OpenTrialDesign replay. Install the package and required engines first.",
    "result <- local({",
    "  path <- tempfile(fileext = '.json')",
    "  on.exit(unlink(path))",
    "  writeLines(c(",
    paste0("    ", project_lines, c(rep(",", length(project_lines) - 1), "")),
    "  ), path, useBytes = TRUE)",
    "  project <- OpenTrialDesign::read_project(path)",
    paste0("  meta <- jsonlite::fromJSON(", meta, ")"),
    "  if (R.version.string != meta$R) warning('Original R version was ', meta$R)",
    "  for (pkg in names(meta$versions)) {",
    "    if (as.character(utils::packageVersion(pkg)) != meta$versions[[pkg]])",
    "      warning('Original version of ', pkg, ' was ', meta$versions[[pkg]])",
    "  }",
    "  original_rng <- RNGkind()",
    "  withr::with_preserve_seed({",
    "    do.call(RNGkind, as.list(meta$rng))",
    "    tryCatch(OpenTrialDesign::execute_project(project),",
    "             finally = do.call(RNGkind, as.list(original_rng)))",
    "  })",
    "})",
    "print(result)"), file)
  invisible(file)
}
