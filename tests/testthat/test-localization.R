test_that("each library entry has labels and assumptions in both locales", {
  path <- function(file) system.file(file, package = "OpenTrialDesign", mustWork = TRUE)
  dictionary <- jsonlite::read_json(path("shiny/translations.json"))
  examples <- utils::read.csv(path("examples/catalog.csv"), stringsAsFactors = FALSE)
  keys <- unique(c(examples$title, examples$assumptions, examples$status))
  expect_length(setdiff(keys, names(dictionary)), 0)
  expect_false(anyDuplicated(names(dictionary)) > 0L)
  expect_true(all(vapply(dictionary, function(pair)
    length(pair) == 2 && all(nzchar(trimws(unlist(pair)))), logical(1))))
  expect_false(any(grepl("</script", unlist(dictionary), ignore.case = TRUE)))
})

test_that("example search accepts translated and canonical labels without changing IDs", {
  skip_if_not_installed("shiny")
  env <- new.env()
  sys.source(system.file("shiny/app.R", package = "OpenTrialDesign"), env)
  shiny::testServer(env$server, {
    session$setInputs(workspace = "Example library", language = "pt-BR",
      example = "TD-023", example_search = "sobrevida com perdas")
    expect_equal(filtered_catalog()$id, "TD-023")
    expect_match(output$catalog_selection$html, "Sobrevida com perdas")
    session$setInputs(example_search = "survival dropout", language = "es")
    expect_equal(filtered_catalog()$id, "TD-023")
    expect_match(output$catalog_selection$html, "Supervivencia con pérdidas")
    session$setInputs(example_search = "", language = "en")
    expect_equal(nrow(filtered_catalog()), 30)
    expect_match(output$catalog_selection$html, "Survival dropout planning")
    session$setInputs(workspace = "Design configuration", language = "es")
    expect_match(output$scientific_review$html, "Hipótesis")
    expect_match(output$scientific_review$html, "DE común")
    session$setInputs(workspace = "Advanced analyses", advanced_method = "crossover_be",
                      language = "pt-BR")
    expect_match(output$scientific_review$html, "dados pareados")
    expect_equal(job_label("Completed: Survival Monte Carlo"), "Concluída · Monte Carlo de sobrevida")
  })
})

test_that("review phrases retain numerical values and scientific inequalities", {
  skip_if_not_installed("shiny")
  env <- new.env()
  sys.source(system.file("shiny/app.R", package = "OpenTrialDesign"), env)
  expect_length(setdiff(env$review_phrases, names(env$translation_catalog)), 0)
  shiny::testServer(env$server, {
    session$setInputs(workspace = "Study planner", language = "es",
      sp_method = "binary_ni_design", sp_margin = .1)
    expect_match(output$scientific_review$html, "Una respuesta mayor")
    expect_match(output$scientific_review$html, "-0.1", fixed = TRUE)
    session$setInputs(workspace = "Example library", example = "TD-023", language = "pt-BR")
    expect_match(output$scientific_review$html, "Sobrevida com perdas")
    session$setInputs(language = "en")
    expect_match(output$scientific_review$html, "Survival dropout planning")
  })
})

test_that("diagnostics preserve parameters, numeric bounds and unknown engine text", {
  env <- new.env()
  for (file in c("advanced.R", "diagnostics.R")) {
    sys.source(system.file("shiny", file, package = "OpenTrialDesign"), env)
  }
  msg <- env$localized_diagnostic
  error <- tryCatch(trial_spec(power = .01), error = conditionMessage)
  expect_identical(msg(error, "en"), error)
  expect_match(msg(error, "pt-BR"), "power.*estritamente entre 0.05 e 1")
  expect_match(msg(error, "es"), "power.*estrictamente entre 0.05 y 1")
  expect_match(msg("mode must be one of greater, less", "pt-BR"), "mode.*greater, less")
  expect_match(msg("PowerTOST requires version 1.5.7 or newer", "es"), "PowerTOST.*1.5.7")
  expect_match(msg("unknown project parameters: xx%s, id", "es"), "xx%s, id", fixed = TRUE)
  expect_match(msg("Fisher power target not reached through 75 participants per arm", "pt-BR"),
               "Fisher.*75 participantes")
  unknown <- "Engine error: risk 1.5% (check inputs)"
  expect_identical(msg(unknown, "es"), unknown)
  expect_null(msg(NULL, "pt-BR"))
  for (template in env$diagnostic_templates) {
    input <- gsub("%s", "17", template, fixed = TRUE)
    for (language in c("pt-BR", "es")) {
      expected <- gsub("%s", "17", env$translated(template, language), fixed = TRUE)
      expect_identical(msg(input, language), expected)
    }
  }
})

test_that("language changes reformat existing errors without re-running the calculation", {
  skip_if_not_installed("shiny")
  env <- new.env()
  sys.source(system.file("shiny/app.R", package = "OpenTrialDesign"), env)
  shiny::testServer(env$server, {
    session$setInputs(language = "pt-BR", endpoint = "normal", effect = 0, calculate = 1)
    original <- planning_errors$fixed
    expect_match(original, "nonzero")
    expect_match(output$fixed_result_summary$html, "diferente de zero")
    expect_match(job_label("failed invalid JSON project"), "arquivo JSON")
    session$setInputs(language = "es")
    expect_match(output$fixed_result_summary$html, "distinto de cero")
    expect_match(job_label("Failed: unknown project parameters: a, b"), "desconocidos.*a, b")
    expect_identical(planning_errors$fixed, original)
    session$setInputs(language = "en")
    expect_match(output$fixed_result_summary$html, original, fixed = TRUE)
    session$setInputs(effect = .5, calculate = 2)
    expect_null(planning_errors$fixed)
    expect_equal(fixed()$data$n_per_arm, 64)
  })
})
