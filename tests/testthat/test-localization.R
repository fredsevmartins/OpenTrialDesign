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
