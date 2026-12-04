test_that("balanced resizing operates before stage-two analysis and legacy JSON preserves its rule", {
  skip_if_not_installed("rpact", "4.4.0")
  project <- trial_project("adaptive_simulation", list(nsim = 250, seed = 818))
  operational <- execute_project(project)
  raw <- rpact::getData(operational$data$native)
  n <- raw$numberOfCumulatedSubjects[raw$trialStop]
  expect_true(all(n %% 2 == 0))
  expect_true(all(n == 80 | n >= 120))
  expect_true(all(n <= 320))
  fixture <- unclass(project)
  fixture$parameters$enrollment_rule <- NULL
  path <- tempfile()
  jsonlite::write_json(fixture, path, auto_unbox = TRUE)
  replay <- read_project(path)
  expect_identical(replay$parameters$enrollment_rule, "legacy_continuous")
  legacy <- execute_project(replay)
  raw <- rpact::getData(legacy$data$native)
  expect_true(any(raw$numberOfCumulatedSubjects[raw$trialStop] %% 2 != 0))
  expect_false(identical(legacy$provenance$project_fingerprint, operational$provenance$project_fingerprint))
})

test_that("margin planning does not skip a feasible smaller integer allocation", {
  skip_if_not_installed("rpact", "4.4.0")
  x <- means_design("superiority", effect = 1.5, allocation_ratio = .35)
  expect_equal(c(x$data$n_control, x$data$n_treatment), c(15, 6))
  prev <- means_design("superiority", effect = 1.5, n_control = 14, n_treatment = 5)
  expect_lt(prev$data$achieved_power, .8)
})

test_that("review names the actual Fisher analysis and separately identifies the planning method", {
  p <- trial_project("fixed_simulation", list(endpoint = "binary", effect = .15, binary_test = "fisher"))
  review <- review_project(p)
  expect_match(review$value[review$field == "Assumptions"], "conditional Fisher exact", ignore.case = TRUE)
  expect_false(grepl("score approximation", review$value[review$field == "Assumptions"]))
  expect_match(review$value[review$field == "Binary analysis"], "sample size planning remains asymptotic")
})

test_that("integer sequential bundles preserve boundaries and achieved power in machine-readable outputs", {
  skip_if_not_installed("rpact", "4.4.0")
  skip_if_not_installed("zip")
  x <- execute_project(trial_project("sequential_means"))
  file <- tempfile(fileext = ".zip")
  folder <- tempfile()
  export_bundle(x, file, include_report = FALSE)
  utils::unzip(file, exdir = folder)
  expect_equal(read.csv(file.path(folder,"boundaries.csv")), x$data$boundaries)
  expect_equal(read.csv(file.path(folder,"enrollment-summary.csv"))$achieved_power, x$data$achieved_power)
  expect_match(x$provenance$project_fingerprint, "^[a-f0-9]{32}$")
})
