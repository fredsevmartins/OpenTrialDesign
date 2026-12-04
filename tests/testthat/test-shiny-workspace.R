load_shiny_workspace <- function() {
  testthat::skip_if_not_installed("shiny")
  env <- new.env()
  app <- source(system.file("shiny/app.R", package = "OpenTrialDesign"), local = env)$value
  expect_s3_class(app, "shiny.appobj")
  env
}

test_that("the redesigned Shiny UI initializes with one instance of each shared control", {
  workspace <- load_shiny_workspace()
  markup <- htmltools::renderTags(workspace$ui)$html
  for (id in c("workspace", "endpoint", "effect", "calculate", "nsim", "report_source",
    "cancel", "fixed", "scientific_review")) {
    matches <- gregexpr(paste0('id="', id, '"'), markup, fixed = TRUE)[[1]]
    expect_length(matches[matches > 0], 1)
  }
  expect_match(markup, '<small>Clinical trial design &amp; simulation</small>', fixed = TRUE)
})

test_that("fixed planning separates the normal and binary snapshots from live inputs", {
  workspace <- load_shiny_workspace()
  shiny::testServer(workspace$server, {
    session$setInputs(workspace = "Sample size and power")
    expect_match(output$fixed_result_summary$html, "No sample size calculation yet")
    session$setInputs(calculate = 1L)
    normal <- sample_size(trial_spec())
    expect_identical(planning$fixed$data, normal$data)
    expect_match(output$fixed_result_summary$html, "Frozen results")
    expect_match(output$fixed_method$html, sprintf("%.17g", normal$data$achieved_power), fixed = TRUE)

    session$setInputs(effect = .8)
    expect_match(output$fixed_result_summary$html, "Outdated")
    expect_identical(planning$fixed$data, normal$data)
    session$setInputs(effect = .5, n = 72)
    expect_match(output$fixed_result_summary$html, "Outdated")
    session$setInputs(calculate = 2L)
    expect_identical(planning$power$data, trial_power(trial_spec(), 72)$data)

    session$setInputs(endpoint = "binary", pcontrol = .3, effect = .15, calculate = 3L)
    binary <- sample_size(trial_spec(endpoint = "binary", p_control = .3, effect = .15))
    expect_equal(planning$fixed$data, binary$data)
    expect_match(output$fixed_result_summary$html, "asymptotic normal approximation")
    expect_match(output$binary_guidance$html, "Binary approximation guidance")
    session$setInputs(alpha = 1, calculate = 4L)
    expect_match(output$fixed_result_summary$html, "Calculation could not be completed")
    expect_identical(planning$fixed$data, binary$data)
  })
})

test_that("opening and switching replay projects cannot change or impersonate the working design", {
  workspace <- load_shiny_workspace()
  a <- tempfile(fileext = ".json")
  b <- tempfile(fileext = ".json")
  write_project(trial_project(parameters = list(effect = .8), title = "Imported A"), a)
  write_project(trial_project(parameters = list(effect = .3), title = "Imported B"), b)
  shiny::testServer(workspace$server, {
    session$setInputs(workspace = "Projects and exports", calculate = 1L)
    session$setInputs(project_file = list(datapath = a), report_source = "imported")
    expect_identical(output$header_project, "Working design")
    expect_equal(dashboard_plan()$data$n_total, 128)
    expect_null(selected())
    session$setInputs(runproject = 1L)
    expect_equal(selected()$data$n_total, 52)
    expect_match(output$report_summary$html, "Imported A")
    expect_match(output$downloads$html, "Imported A")
    expect_equal(dashboard_plan()$data$n_total, 128)
    session$setInputs(effect = .6)
    expect_equal(selected()$data$n_total, 52)
    expect_false(dashboard_plan()$data$n_total == 128)
    session$setInputs(project_file = list(datapath = b))
    expect_null(selected())
    expect_match(output$project_metadata$html, "Imported B")
    expect_false(grepl("Imported A", output$report_summary$html))
    session$setInputs(runproject = 2L)
    expect_equal(selected()$project$title, "Imported B")
    expect_false(identical(selected()$data$n_total, 52))
    session$setInputs(report_source = "fixed")
    expect_equal(selected()$data$n_total, 128)
  })
})
