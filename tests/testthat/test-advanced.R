test_that("one-sided Dunnett controls the family with a shared control", {
  d <- dunnett_design()$data
  expect_equal(d$n_per_arm, 82)
  expect_equal(d$n_total, 328)
  expect_equal(d$familywise_error, .025, tolerance = 1e-9)
  expect_lt(d$previous_power, .8)
  expect_gte(d$achieved_power, .8)
  expect_gt(d$critical_z, qnorm(.975))
  expect_lt(d$critical_z, qnorm(1-.025/3))
  # Independent check using a bivariate normal conditional on the first contrast.
  z <- dunnett_design(2)$data$critical_z
  joint <- integrate(function(x) dnorm(x)*pnorm((z-.5*x)/sqrt(.75)),
                     -Inf, z, rel.tol = 1e-11)$value
  expect_equal(joint, .975, tolerance = 1e-9)
  expect_error(dunnett_design(1))
  expect_error(dunnett_design(21))
  expect_error(dunnett_design(sd = 0))
})

test_that("balanced crossover agrees with the PowerTOST sample size search", {
  expect_error(crossover_be(ratio = .8))
  expect_error(crossover_be(cv = 0))
  skip_if_not_installed("PowerTOST")
  for (cv in c(.2, .35)) {
    ref <- PowerTOST::sampleN.TOST(CV = cv, print = FALSE)
    d <- crossover_be(cv)$data
    expect_equal(d$n_total, ref[["Sample size"]])
    expect_equal(d$achieved_power, ref[["Achieved power"]])
    expect_lt(d$previous_power, .8)
    expect_equal(d$n_total, 2*d$n_per_sequence)
  }
})

test_that("beta-binomial superiority matches numerical integration", {
  d <- bayesian_binary()$data
  ref <- integrate(function(x) dbeta(x,46,56)*pbeta(x,31,71), 0, 1, rel.tol = 1e-11)
  expect_equal(d$superiority_probability, ref$value, tolerance = 1e-10)
  expect_true(d$threshold_met)
  expect_equal(bayesian_binary(treatment_events = 30)$data$superiority_probability, .5)
  expect_equal(bayesian_binary(control_events = 45, treatment_events = 30)$data$superiority_probability,
               1-ref$value, tolerance = 1e-9)
  expect_error(bayesian_binary(prior_a = .5))
  expect_error(bayesian_binary(control_events = 101))
})

test_that("recruitment predictions recover Poisson thinning and preserve RNG state", {
  set.seed(91)
  old <- .Random.seed
  d <- recruitment_simulation(rate_cv = 0, nsim = 10000)$data
  expect_identical(.Random.seed, old)
  expect_identical(recruitment_simulation(rate_cv = 0, nsim = 10000)$data, d)
  expect_lt(abs(d$deadline_probability - pgamma(10, shape = 128, rate = 16*.8)), .02)
  expect_lt(d$months_p05, d$months_median)
  expect_gt(d$months_p95, d$months_median)
  expect_equal(recruitment_simulation(deadline_months = 8)$data$deadline_probability, 0)
  expect_error(recruitment_simulation(rate_cv = -.1))
  expect_error(recruitment_simulation(nsim = 100001))
})

test_that("advanced workflows replay from JSON and standalone R scripts", {
  for (w in c("dunnett_design", "crossover_be", "bayesian_binary", "recruitment_simulation")) {
    if (w == "crossover_be" && !requireNamespace("PowerTOST", quietly = TRUE)) next
    p <- trial_project(w)
    expect_true("Method" %in% review_project(p)$field)
    path <- tempfile()
    write_project(p, path)
    x <- execute_project(read_project(path))
    expect_equal(x$data, execute_project(p)$data)
    export_script(x, path)
    env <- new.env()
    invisible(utils::capture.output(sys.source(path, envir = env)))
    expect_equal(env$result$data, x$data)
  }
})

test_that("Word reports have localized content and validate locale", {
  x <- execute_project(trial_project("dunnett_design"))
  expect_error(render_report(x, tempfile(), language = "xx"), "language")
  skip_if_not_installed("rmarkdown")
  skip_if_not(rmarkdown::pandoc_available())
  doc <- tempfile(fileext = ".docx")
  withr::local_options(list(digits = 8))
  render_report(x, doc, "docx", "es")
  expect_equal(getOption("digits"), 8)
  xml <- utils::unzip(doc, "word/document.xml", exdir = tempfile())
  body <- paste(readLines(xml, warn = FALSE, encoding = "UTF-8"), collapse = "")
  expect_match(body, "Informe del estudio")
  expect_match(body, "328")
})

test_that("localized advanced analyses retain frozen data", {
  skip_if_not_installed("shiny")
  env <- new.env()
  sys.source(system.file("shiny/app.R", package = "OpenTrialDesign"), env)
  shiny::testServer(env$server, {
    session$setInputs(workspace = "Advanced analyses", advanced_method = "dunnett_design",
      advanced_go = 1, report_source = "advanced", language = "es")
    expect_equal(selected()$data$n_total, 328)
    expect_match(output$advanced_summary$html, "Potencia por comparación")
    session$setInputs(language = "pt-BR", dunnett_design_treatments = 4)
    expect_match(output$advanced_summary$html, "Desatualizado")
    expect_equal(selected()$data$n_total, 328)
    session$setInputs(advanced_go = 2)
    expect_equal(selected()$data$n_total, 5*dunnett_design(4)$data$n_per_arm)
  })
})
