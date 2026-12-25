test_that("project choices require full names before review or execution", {
  cases <- list(
    fixed_simulation = list(endpoint = "bin", alternative = "g", binary_test = "f"),
    means_simulation = list(hypothesis = "non"),
    sequential_design = list(engine = "rp", spending = "P", futility = "bind"),
    adaptive_simulation = list(enrollment_rule = "bal")
  )
  for (workflow in names(cases)) {
    for (key in names(cases[[workflow]])) {
      expect_error(trial_project(workflow, cases[[workflow]][key]), key,
                   class = "otd_input_error")
    }
  }

  p <- trial_project("fixed_simulation", list(endpoint = "binary", effect = .15,
                                              binary_test = "fisher", nsim = 20))
  path <- tempfile(fileext = ".json")
  write_project(p, path)
  saved <- read_project(path)
  review <- review_project(saved)
  expect_match(review$value[review$field == "Binary analysis"], "Fisher")
  expect_match(execute_project(saved)$provenance$method, "Fisher")

  p$parameters$binary_test <- "f"
  jsonlite::write_json(unclass(p), path, auto_unbox = TRUE)
  expect_error(read_project(path), "binary_test")
  expect_error(review_project(p), "binary_test")
  expect_error(execute_project(p), "binary_test")
})

test_that("non-PH grids reserve both profile seeds unless preservation is explicit", {
  p <- trial_project("nonph_simulation", list(seed = 2026, nsim = 10))
  vary <- list(events = c(90, 100))
  seeds <- function(grid) unname(vapply(grid, function(x) x$parameters$seed, numeric(1)))
  expect_equal(seeds(scenario_grid(p, vary)), c(2026, 2028))
  expect_equal(seeds(scenario_grid(p, vary, "preserve")), c(2026, 2026))
  high <- trial_project("nonph_simulation", list(seed = .Machine$integer.max - 3))
  expect_error(scenario_grid(high, vary), "seed")
})

test_that("scenario CSV records frozen inputs and separates them from result columns", {
  grid <- scenario_grid(trial_project(), list(effect = c(.3, .5), power = c(.8, .9)))
  grid$binary <- trial_project("fixed_simulation", list(endpoint = "binary", null = TRUE,
    p_control = .2, binary_test = "fisher", nsim = 10, seed = 27))
  answer <- run_scenarios(grid)
  csv <- tempfile()
  utils::write.csv(result_table(answer), csv, row.names = FALSE)
  rows <- utils::read.csv(csv)
  expect_false(anyDuplicated(names(answer$data$summary)) > 0)
  for (id in names(grid)) {
    d <- rows[rows$scenario == id, ]
    p <- grid[[id]]$parameters
    expect_gt(nrow(d), 0)
    for (key in setdiff(names(p), "seed")) {
      expect_equal(unique(d[[paste0("input_", key)]]), p[[key]])
    }
  }
  expect_equal(unique(rows$seed[rows$scenario == "binary"]), 27)
  expect_true(all(is.na(rows$input_nsim[rows$scenario == "S001"])))
})

test_that("non-PH scenario output preserves each profile seed and hazard vector", {
  skip_if_not_installed("rpact", "4.4.0")
  p <- trial_project("nonph_simulation", list(seed = 42, nsim = 10))
  x <- run_scenarios(scenario_grid(p, list(events = c(90, 100))))$data$summary
  expect_equal(x$seed, c(42, 42, 44, 44))
  expect_equal(x$simulation_seed, 42:45)
  expect_equal(jsonlite::fromJSON(x$input_lambda_treatment[1]), p$parameters$lambda_treatment)
})
