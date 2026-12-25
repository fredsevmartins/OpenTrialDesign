# Labels in the catalog are display-only. Project keys never change with language.
catalog_path <- system.file("shiny/translations.json", package = "OpenTrialDesign")
translation_catalog <- jsonlite::read_json(catalog_path, simplifyVector = FALSE)
# Phrases for the parameterized descriptions returned by review_project().
review_phrases <- c(
  "replications per scenario; marginal exact binomial 95% intervals and MCSE",
  "events; no administrative follow-up cap; abort if any target is unreached",
  "per one-sided TOST component; global IUT level alpha, not 2*alpha",
  "Higher response is better. H0: treatment minus control <=",
  "this count diagnostic does not establish calibration",
  "Conditional Fisher exact test. Search from 2 through",
  "events or administrative cap, whichever occurs first",
  "sparse counts: asymptotic calibration may be poor",
  "Minimum expected successes/failures per arm:", "Constrained score approximation, control",
  "Balanced ANCOVA, baseline coefficients", "screens/site/month, failure fraction",
  "Upper efficacy boundary; futility:", "treatment:control block allocation",
  "Expected fraction lost in each arm", "per site, screen and participant",
  "Planned treatment/control ratio", "pooled t test of cluster means",
  "evaluable participants per arm", "one-sided upper efficacy tail",
  "all times use one common unit", "startup and follow-up months",
  "one-sided lower-tail benefit", "prespecified clinical margin", "additional stage-two bounds",
  "strictly inside both bounds", "Uniform recruitment over", "target conditional power",
  "within-arm R squared", "additional follow-up", "Equal cluster sizes", "independent dropout",
  "Independent dropout", "maximum enrollment", "First-stage total", "total, two-sided",
  "One analysis at", "Uniform accrual", "total two-sided", "Control median", "treatment risk",
  "Alternative HR", "planned total", "Control risk", "nonbinding", "Treatment", "two-sided",
  "OR effect", "one-sided", "treatment", "Common SD", "per arm", "control", "binding", "by time",
  "sites,", "effect", "none", "and", "SD", "At", "to")
review_pattern <- paste0("(?<![[:alpha:]])(?:", paste0("\\Q", review_phrases,
  "\\E", collapse = "|"), ")(?![[:alpha:]])")

translated <- function(text, language) {
  if (!language %in% c("pt-BR", "es")) return(text)
  vapply(text, function(key) {
    if (is.na(key) || !nzchar(key)) return(key)
    pair <- translation_catalog[[key]]
    if (is.null(pair)) key else pair[[if (language == "es") 2 else 1]]
  }, character(1), USE.NAMES = FALSE)
}
advanced_names <- c("Dunnett comparisons" = "dunnett_design",
  "Crossover bioequivalence" = "crossover_be",
  "Bayesian binary comparison" = "bayesian_binary",
  "Recruitment uncertainty" = "recruitment_simulation")
advanced_fields <- c(treatments = "Active arms", effect = "Mean difference", sd = "Known SD",
  alpha = "One-sided alpha", power = "Target power", cv = "Within-subject CV",
  ratio = "Test / reference ratio", lower = "Lower ratio limit", upper = "Upper ratio limit",
  control_n = "Control participants", control_events = "Control responders",
  treatment_n = "Treatment participants", treatment_events = "Treatment responders",
  prior_a = "Beta prior shape a", prior_b = "Beta prior shape b", threshold = "Decision threshold",
  n_total = "Participants to randomize", sites = "Recruiting sites", screen_rate = "Screens per site per month",
  screen_failure = "Screen failure fraction", startup_months = "Startup months", followup_months = "Follow-up months",
  cost_site = "Per site", cost_screen = "Per screen", cost_patient = "Per participant",
  currency = "Currency", rate_cv = "Screening rate CV", deadline_months = "Deadline in months",
  nsim = "Replications", seed = "Random seed")
advanced_notes <- c(
  dunnett_design = "One-sided familywise alpha. Power applies to each comparison with the shared control, assuming known SD and equal arm sizes.",
  crossover_be = "Balanced AB/BA, log-scale TOST and complete paired data. Specify a fractional CV and justify the ratio limits and washout.",
  bayesian_binary = "Enter aggregate counts of favorable responses. Both arms start with the same independent beta prior. Posterior thresholds do not guarantee type I error control.",
  recruitment_simulation = "Sites open together. A shared lognormal multiplier varies the Poisson screening rate. The deadline includes startup and follow-up.")
advanced_ui <- function() {
  fields <- lapply(unname(advanced_names), function(w) {
    params <- trial_project(w)$parameters
    conditionalPanel(sprintf("input.advanced_method === '%s'", w),
      parameter_group(names(advanced_names)[match(w, advanced_names)],
        description = advanced_notes[[w]],
        lapply(names(params), function(k) {
          id <- paste(w, k, sep = "_")
          if (k == "currency") return(native_select(id, "Currency", c("BRL","USD","EUR")))
          numericInput(id, advanced_fields[[k]], params[[k]], min = 0,
            step = if (k %in% c("treatments","control_n","control_events","treatment_n","treatment_events",
              "prior_a","prior_b","n_total","sites","nsim","seed")) 1 else NA)
        })))
  })
  analysis_page("Advanced analyses", "Compare arms, assess equivalence or explore uncertainty.", "microscope",
    tagList(native_select("advanced_method", "Method", advanced_names), fields,
      actions(actionButton("advanced_go", "Run analysis", class = "btn-primary"))),
    uiOutput("advanced_summary"), "Study parameters", "Results")
}

advanced_project <- function(input) {
  w <- input$advanced_method
  if (is.null(w)) w <- "dunnett_design"
  if (!w %in% advanced_names) stop("Unknown method")
  params <- trial_project(w)$parameters
  for (k in names(params)) {
    v <- input[[paste(w, k, sep = "_")]]
    if (!is.null(v)) params[[k]] <- v
  }
  trial_project(w, params, names(advanced_names)[match(w, advanced_names)])
}

advanced_result <- function(x, stale, language) {
  tr <- function(s) translated(s, language)
  if (is.null(x)) return(empty_result(tr("No analysis yet"), tr("Select a method and run the analysis.")))
  w <- x$project$workflow
  d <- x$data
  fmt <- function(x, digits = 0) formatC(x, digits = digits, format = "f",
    decimal.mark = if (language == "en") "." else ",", big.mark = if (language == "en") "," else ".")
  pct <- function(x) paste0(fmt(100*x, 2), "%")
  interval <- function(a, b) paste(pct(a), pct(b), sep = " – ")
  pair <- function(label, v) div(class = "sp-check", span(tr(label)), strong(v))
  rows <- switch(w,
    dunnett_design = tagList(pair("Participants per arm", fmt(d$n_per_arm)), pair("Total sample size", fmt(d$n_total)),
      pair("Critical z", fmt(d$critical_z, 5)), pair("Familywise error", pct(d$familywise_error)),
      pair("Power per comparison", pct(d$achieved_power))),
    crossover_be = tagList(pair("Participants per sequence", fmt(d$n_per_sequence)),
      pair("Total sample size", fmt(d$n_total)), pair("Confidence level", pct(d$confidence_level)),
      pair("Equivalence power", pct(d$achieved_power))),
    bayesian_binary = tagList(pair("Posterior superiority probability", pct(d$superiority_probability)),
      pair("Decision threshold", pct(d$threshold)),
      pair("Decision", tr(if (d$threshold_met) "Threshold met" else "Below threshold")),
      pair("Control mean and 95% credible interval", paste(pct(d$control_mean), interval(d$control_lower,d$control_upper),sep=" · ")),
      pair("Treatment mean and 95% credible interval", paste(pct(d$treatment_mean), interval(d$treatment_lower,d$treatment_upper),sep=" · ")),
      pair("Posterior mean difference", pct(d$posterior_difference))),
    recruitment_simulation = tagList(pair("Median duration in months", fmt(d$months_median,2)),
      pair("Predictive months (P05 – P95)", paste(fmt(d$months_p05,2), fmt(d$months_p95,2), sep=" – ")),
      pair("Median cost", paste(d$currency, fmt(d$cost_median,2))),
      pair("Predictive costs (P05 – P95)", paste(d$currency, fmt(d$cost_p05,2), "–", fmt(d$cost_p95,2))),
      pair("Probability of meeting deadline", pct(d$deadline_probability)),
      pair("95% Monte Carlo interval", interval(d$deadline_lower,d$deadline_upper))))
  tagList(div(class = if (stale) "otd-calculation-issue" else "otd-note", role = "status",
    tr(if (stale) "Outdated. Recalculate after editing assumptions." else "Frozen plan. Export it under Projects and exports.")),
    result_card(tr(x$project$title), tr(advanced_notes[[w]]), "chart-simple", rows),
    technical_details(label = tr("Technical details"), tags$pre(paste(utils::capture.output(print(x)), collapse = "\n"))))
}
