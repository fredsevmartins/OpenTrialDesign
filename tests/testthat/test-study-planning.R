test_that("ANCOVA accounts for residual variance and fitted coefficients", {
  d <- ancova_design()$data
  expect_equal(d$n_per_arm, 49)
  expect_equal(d$residual_sd, sqrt(.75))
  expect_equal(d$df, 95)
  # Independent noncentral t reference using scipy.stats.nct.
  expect_equal(d$achieved_power, .8075150104069948, tolerance = 1e-8)
  expect_lt(d$previous_power, .8)
  raw <- ancova_design(r_squared = 0, covariates = 0)
  expect_equal(raw$data$n_total, sample_size(trial_spec())$data$n_total)
  expect_error(ancova_design(covariates = 0), "r_squared")
  expect_error(ancova_design(r_squared = 1), "r_squared")
  expect_error(ancova_design(covariates = 1.1), "integer")
  expect_error(ancova_design(effect = 0), "nonzero")
})

test_that("NI sizing uses the constrained likelihood on the risk difference boundary", {
  for (row in list(c(.7,.7,.1,329), c(.5,.5,.1,390), c(.4,.44,.08,265))) {
    pc <- row[1]
    pt <- row[2]
    m <- row[3]
    d <- binary_ni_design(pc, pt, m)$data
    loglik <- function(t) pt*log(t) + (1-pt)*log1p(-t) +
      pc*log(t+m) + (1-pc)*log1p(-t-m)
    est <- stats::optimize(loglik, interval = c(0,1-m), maximum = TRUE, tol = 1e-11)
    expect_equal(d$null_treatment, est$maximum, tolerance = 1e-7)
    expect_equal(d$null_treatment - d$null_control, -m)
    expect_equal(d$n_per_arm, row[4])
    expect_gte(d$achieved_power, .8)
    expect_lt(d$previous_power, .8)
  }
  expect_error(binary_ni_design(.7,.5,.1), "margin")
  expect_error(binary_ni_design(margin = 0), "margin")
  expect_error(binary_ni_design(p_treatment = 1), "p_treatment")
})

test_that("cluster randomization uses cluster means and whole clusters", {
  d <- cluster_design()$data
  expect_equal(d$design_effect, 1.95)
  expect_equal(d$clusters_per_arm, 8)
  expect_equal(d$n_total, 320)
  expect_equal(d$df, 14)
  expect_equal(d$achieved_power, .8453578164728941, tolerance = 1e-8)
  expect_equal(d$achieved_power, stats::power.t.test(n = 8, delta = .5,
    sd = sqrt(1.95/20), strict = TRUE)$power)
  expect_lt(d$previous_power, .8)
  expect_gt(cluster_design(icc = .2)$data$clusters_total, d$clusters_total)
  expect_error(cluster_design(icc = -.01), "icc")
  expect_error(cluster_design(cluster_size = 1), "cluster_size")
})

test_that("operations use screened and randomized counts for distinct costs", {
  x <- recruitment_plan(128, sites = 4, screen_rate = 5, screen_failure = .2,
    startup_months = 1, followup_months = 3, cost_site = 100, cost_screen = 2,
    cost_patient = 50, currency = "USD")$data
  expect_equal(x$screened, 160)
  expect_equal(x$recruitment_months, 8)
  expect_equal(x$total_months, 12)
  expect_equal(x$total_cost, 7120)
  expect_identical(x$currency, "USD")
  expect_error(recruitment_plan(sites = 0), "sites")
  expect_error(recruitment_plan(screen_rate = 0), "screen_rate")
  expect_error(recruitment_plan(screen_failure = 1), "screen_failure")
  expect_error(recruitment_plan(cost_site = -1), "cost_site")
  expect_error(recruitment_plan(currency = "usd"), "currency")
})

test_that("planner projects freeze the correct method and budget through JSON and R replay", {
  for (w in c("ancova_design", "binary_ni_design", "cluster_design", "recruitment_plan")) {
    args <- if (w == "recruitment_plan") list(n_total = 51) else list(include_operations = TRUE)
    p <- trial_project(w, c(args, list(screen_failure = .25, cost_site = 1200)))
    path <- tempfile()
    write_project(p, path)
    x <- execute_project(read_project(path))
    expect_equal(x$data$site_cost, 9600)
    expect_equal(x$data$screened, ceiling(x$data$n_total/.75))
    expect_true("Recruitment" %in% review_project(p)$field)
    expect_equal(x$data, execute_project(p)$data)
    export_script(x, path)
    env <- new.env()
    invisible(utils::capture.output(sys.source(path, envir = env)))
    expect_equal(env$result$data, x$data)
  }
  expect_null(execute_project(trial_project("ancova_design"))$data$total_cost)
  expect_error(trial_project("cluster_design", list(n_total = 5)), "unknown")
})

test_that("the planner keeps frozen assumptions and translates its results", {
  skip_if_not_installed("shiny")
  env <- new.env()
  sys.source(system.file("shiny/app.R", package = "OpenTrialDesign"), env)
  shiny::testServer(env$server, {
    session$setInputs(workspace = "Study planner", sp_method = "cluster_design",
      sp_calculate = 1, report_source = "planner", language = "pt-BR", check_scope = "planner")
    expect_equal(selected()$data$n_total, 320)
    expect_match(output$sp_results$html, "8 grupos por braço")
    expect_match(output$design_checks$html, "Verificações científicas")
    session$setInputs(sp_icc = .2)
    expect_match(output$sp_results$html, "Desatualizado")
    expect_equal(selected()$data$n_total, 320)
    session$setInputs(language = "en", sp_method = "binary_ni_design",
                      sp_include_operations = FALSE, sp_calculate = 2)
    expect_equal(selected()$data$n_total, 658)
    expect_null(selected()$data$total_cost)
    expect_match(output$sp_results$html, "Binary noninferiority")
    session$setInputs(sp_method = "recruitment_plan", sp_n_total = 30, sp_calculate = 3)
    expect_equal(selected()$data$n_total, 30)
    expect_match(output$sp_results$html, "No power calculation")
  })
})
