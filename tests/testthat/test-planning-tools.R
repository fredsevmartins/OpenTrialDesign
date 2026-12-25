test_that("enumeration agrees with independent stats tests in all directions", {
  n <- 8
  grid <- expand.grid(treatment = 0:n, control = 0:n)
  for (direction in c("two.sided", "greater", "less")) {
    s <- trial_spec("binary", effect = if (direction == "less") -.25 else .25,
                    p_control = .4, alternative = direction)
    reject <- vapply(seq_len(nrow(grid)), function(i) {
      counts <- as.numeric(grid[i, ])
      score <- if (sum(counts) %in% c(0, 2*n)) 1 else
        suppressWarnings(stats::prop.test(counts, c(n,n), alternative = direction,
                                          correct = FALSE)$p.value)
      exact <- stats::fisher.test(cbind(counts, n-counts), alternative = direction)$p.value
      unname(c(score, exact)) <= s$alpha
    }, logical(2))
    enumerate <- function(pt) drop(reject %*% (stats::dbinom(grid$treatment, n, pt) *
                                               stats::dbinom(grid$control, n, .4)))
    tab <- result_table(binary_calibration(s, n))
    expect_equal(tab$null_rejection, enumerate(.4), tolerance = 1e-12)
    expect_equal(tab$power, enumerate(.4 + s$effect), tolerance = 1e-12)
  }
})

test_that("exact planning matches independent calibration and checks the search bound", {
  s <- trial_spec("binary", effect = .15)
  tab <- result_table(binary_calibration(s, 163))
  expect_equal(tab$power, c(.800596333069161, .768279282695477), tolerance = 1e-11)
  expect_equal(binary_calibration(trial_spec("binary", effect=.15, p_control=.5),
                                  50)$data$summary$null_rejection[1], .0568890803367864)
  expect_error(fisher_sample_size(s, 173), "not reached")
  plan <- fisher_sample_size(s, 174, loss = .15)
  expect_equal(plan$data$n_per_arm, 174)
  expect_equal(plan$data$recruit_per_arm, 205)
  expect_equal(plan$data$achieved_power, binary_calibration(s,174)$data$summary$power[2])
  expect_error(binary_calibration(trial_spec(), 10), "binary")
  expect_error(binary_calibration(s, 1001), "1000")
  expect_error(fisher_sample_size(s, 3.5), "integer")
})

test_that("loss adjustment preserves evaluable counts and precision planning is explicit", {
  x <- execute_project(trial_project(parameters = list(loss = .15)))
  expect_equal(x$data$n_total, 128)
  expect_equal(x$data$recruit_total, 152)
  expect_equal(x$data$achieved_power, sample_size(trial_spec())$data$achieved_power)
  expect_error(sample_size(trial_spec(), -1), "loss")
  expect_error(sample_size(trial_spec(), 1), "loss")
  expect_equal(mc_replications(), 9604)
  expect_equal(mc_replications(.005, .8), 24586)
  expect_error(mc_replications(0), "half_width")
  expect_error(mc_replications(.01, 1), "probability")
})

test_that("new binary projects round trip and review names the intended tests", {
  for (workflow in c("fixed_calibration", "fixed_fisher")) {
    p <- trial_project(workflow)
    file <- tempfile()
    write_project(p, file)
    q <- read_project(file)
    expect_equal(p, q)
    expect_true(any(grepl("Fisher", review_project(q)$value)))
    expect_equal(execute_project(q)$data, execute_project(p)$data)
    expect_error(trial_project(workflow, list(endpoint = "normal")), "binary")
  }
})

test_that("exported scripts replay frozen data, preserving caller RNG and treating titles as data", {
  withr::local_seed(43)
  p <- trial_project("fixed_simulation", list(nsim = 100, seed = 2026),
                     "quotes ' \"\nstop('must not run') # café")
  x <- execute_project(p)
  zip <- tempfile(fileext = ".zip")
  out <- tempfile()
  export_bundle(x, zip, include_report = FALSE)
  utils::unzip(zip, exdir = out)
  withr::with_seed(12, {
    before <- .Random.seed
    env <- new.env()
    invisible(utils::capture.output(sys.source(file.path(out, "replay.R"), envir = env)))
    expect_identical(.Random.seed, before)
    expect_equal(env$result$data, x$data)
    expect_equal(env$result$project$title, p$title)
    expect_identical(env$result$provenance$rng, x$provenance$rng)
  }, .rng_kind = "L'Ecuyer-CMRG")
  x$project$parameters$effect <- .8
  expect_error(export_script(x, tempfile()), "snapshot")
})

test_that("Shiny exposes calibration, Fisher sizing, precision and frozen exports", {
  skip_if_not_installed("shiny")
  env <- new.env()
  sys.source(system.file("shiny/app.R", package = "OpenTrialDesign"), env)
  shiny::testServer(env$server, {
    session$setInputs(endpoint = "binary", pcontrol = .3, effect = .15, n = 163,
                      loss_pct = 15, workspace = "Sample size and power",
                      calculate = 1, calibrate = 1, plan_fisher = 1, mc_width = 1,
                      report_source = "fisher")
    expect_equal(planning$calibration$data$summary$n_per_arm, c(163,163))
    expect_equal(selected()$data$n_per_arm, 174)
    expect_equal(planning$fixed$data$recruit_total, 384)
    expect_match(output$exact_results$html, "174 evaluable")
    expect_match(output$downloads$html, "Export R script")
    expect_equal(mc_count(), 9604)
    session$setInputs(loss_pct = 10)
    expect_match(output$exact_results$html, "Outdated")
    expect_match(output$fixed_result_summary$html, "Outdated")
  })
})
