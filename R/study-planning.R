# Integer search for monotone analytical power. Re-evaluate the returned
# allocation and its predecessor to make the rounding decision auditable.
plan_integer <- function(prob, minimum, target, limit) {
  lo <- minimum
  hi <- minimum
  evaluate <- function(n) {
    p <- prob(n)
    if (!is.finite(p)) fail("Non-finite planning power")
    p
  }
  while (evaluate(hi) < target) {
    if (hi >= limit) fail("Required enrollment exceeds the supported range")
    hi <- min(limit, hi * 2)
  }
  while (lo < hi) {
    mid <- floor((lo + hi) / 2)
    if (evaluate(mid) >= target) hi <- mid else lo <- mid + 1
  }
  list(units_per_arm = lo, achieved_power = evaluate(lo),
       previous_power = if (lo > minimum) evaluate(lo - 1) else NA_real_)
}

check_target <- function(alpha, power) {
  scalar(alpha, "alpha", 0, .5)
  scalar(power, "power", alpha, 1)
}

mean_plan <- function(effect, sd, alpha, power, covariates = 0, size = 1) {
  check_target(alpha, power)
  scalar(effect, "effect", -Inf, Inf)
  if (effect == 0) fail("effect must be nonzero")
  scalar(sd, "sd", 0, Inf)
  probability <- function(n) {
    df <- 2*n - 2 - covariates
    critical <- stats::qt(alpha / 2, df, lower.tail = FALSE)
    delta <- abs(effect) / sd * sqrt(n / 2)
    stats::pt(critical, df, ncp = delta, lower.tail = FALSE) +
      stats::pt(-critical, df, ncp = delta)
  }
  minimum <- max(2, ceiling((3 + covariates) / 2))
  limit <- floor((.Machine$integer.max - 1) / (2 * size))
  if (minimum > limit) fail("Minimum design exceeds the supported range")
  d <- plan_integer(probability, minimum, power, limit)
  d$df <- 2*d$units_per_arm - 2 - covariates
  d$n_per_arm <- size * d$units_per_arm
  d$n_total <- 2*d$n_per_arm
  d
}

#' Plan a two-arm baseline-adjusted normal comparison
#'
#' Conditional noncentral t approximation assuming balanced covariates,
#' parallel slopes and a known planning value for the residual variance.
#' @param effect Treatment minus control mean difference.
#' @param sd Marginal outcome standard deviation.
#' @param r_squared Fraction of within-arm variance explained by baseline predictors.
#' @param covariates Number of baseline regression coefficients excluding intercept and treatment.
#' @param alpha Total two-sided error probability.
#' @param power Target power.
#' @return An otd_result with integer arm sizes and adjusted planning power.
#' @export
ancova_design <- function(effect = .5, sd = 1, r_squared = .25, covariates = 1,
                          alpha = .05, power = .8) {
  spec <- as.list(environment())
  scalar(sd, "sd", 0, Inf)
  unit_fraction(r_squared, "r_squared")
  integer_count(covariates, "covariates", 0)
  if (covariates == 0 && r_squared != 0) fail("Without covariates r_squared must be zero")
  residual <- sd * sqrt(1 - r_squared)
  d <- mean_plan(effect, residual, alpha, power, covariates)
  d$residual_sd <- residual
  result("ANCOVA sample size", d, spec, "stats", "Balanced ANCOVA noncentral t approximation",
    c("Two-sided superiority with independent normal residuals and common slopes",
      "Assumes covariate balance. Random imbalance can reduce achieved power.",
      "Prespecify baseline predictors and verify the assumed within-arm R squared."))
}

unit_fraction <- function(x, name) {
  scalar(x, name, -Inf, 1)
  if (x < 0) fail(paste(name, "must be nonnegative"))
}

#' Plan binary noninferiority on the absolute risk difference scale
#'
#' Higher response is better. The null boundary is treatment minus control
#' equal to minus margin. Uses a large-sample constrained score approximation.
#' @param p_control,p_treatment Assumed response probabilities.
#' @param margin Prespecified positive absolute loss margin.
#' @param alpha One-sided type I error.
#' @param power Target power.
#' @return An otd_result with equal arm sizes and constrained null probabilities.
#' @export
binary_ni_design <- function(p_control = .7, p_treatment = .7, margin = .1,
                             alpha = .025, power = .8) {
  spec <- as.list(environment())
  check_target(alpha, power)
  scalar(p_control, "p_control", 0, 1)
  scalar(p_treatment, "p_treatment", 0, 1)
  scalar(margin, "margin", 0, 1)
  gap <- p_treatment - p_control + margin
  if (gap <= 0 || p_treatment <= p_control - margin) fail("Assumed difference must exceed the negative margin")
  # Constrained expected log-likelihood score with positive denominators
  # cleared. Parameterize the treatment risk on [0, 1 - margin].
  score <- function(t) {
    c0 <- t + margin
    (p_treatment - t) * c0 * (1 - c0) + (p_control - c0) * t * (1 - t)
  }
  t0 <- stats::uniroot(score, c(0, 1 - margin), tol = 1e-13)$root
  c0 <- t0 + margin
  if (t0 <= 0 || c0 >= 1) fail("Constrained null is too close to a probability boundary")
  sigma0 <- sqrt(t0*(1-t0) + c0*(1-c0))
  sigma1 <- sqrt(p_control*(1-p_control) + p_treatment*(1-p_treatment))
  critical <- stats::qnorm(alpha, lower.tail = FALSE)
  probability <- function(n) stats::pnorm((sqrt(n)*gap - critical*sigma0) / sigma1)
  d <- plan_integer(probability, 2, power, floor((.Machine$integer.max - 1)/2))
  d$n_per_arm <- d$units_per_arm
  d$n_total <- 2*d$n_per_arm
  d$null_control <- c0
  d$null_treatment <- t0
  risks <- c(t0, c0, p_control, p_treatment)
  d$minimum_expected_count <- d$n_per_arm * min(risks, 1 - risks)
  result("Binary noninferiority sample size", d, spec, "stats",
    "Farrington-Manning large-sample score planning approximation",
    c("Equal allocation and independent Bernoulli responses. Higher response is better.",
      "One-sided risk difference. Clinically justify the margin before use.",
      "Verify finite-sample calibration, especially with sparse outcomes."))
}

#' Plan an equal-size cluster randomized trial for a normal outcome
#'
#' The analysis is a two-sided pooled t test of independent cluster means.
#' @param effect Treatment minus control mean difference.
#' @param sd Marginal individual standard deviation.
#' @param cluster_size Participants per cluster, at least two.
#' @param icc Intracluster correlation from zero to less than one.
#' @param alpha Total two-sided error probability.
#' @param power Target power.
#' @return An otd_result with cluster and participant counts.
#' @export
cluster_design <- function(effect = .5, sd = 1, cluster_size = 20, icc = .05,
                           alpha = .05, power = .8) {
  spec <- as.list(environment())
  integer_count(cluster_size, "cluster_size", 2)
  unit_fraction(icc, "icc")
  scalar(sd, "sd", 0, Inf)
  inflation <- 1 + (cluster_size - 1)*icc
  d <- mean_plan(effect, sd * sqrt(inflation / cluster_size), alpha, power, size = cluster_size)
  d$clusters_per_arm <- d$units_per_arm
  d$clusters_total <- 2*d$clusters_per_arm
  d$design_effect <- inflation
  result("Cluster randomized sample size", d, spec, "stats", "Pooled t test on cluster means",
    c("Independent, equally sized clusters with normal cluster means",
      "Common exchangeable intracluster correlation and variance",
      "Check cluster availability and sensitivity to unequal sizes and cluster losses."))
}

#' Estimate recruitment duration and itemized study costs
#'
#' Sites activate together after startup. Throughput is screened people per
#' site per month. The model uses a deterministic average screening yield.
#' @param n_total Required participants to randomize.
#' @param sites Number of recruiting sites.
#' @param screen_rate People screened per site per month.
#' @param screen_failure Expected fraction failing screening.
#' @param startup_months,followup_months Startup duration and follow-up after last randomization.
#' @param cost_site,cost_screen,cost_patient Costs per activated site, screen and randomized participant.
#' @param currency Currency code, one of BRL, USD or EUR.
#' @return An otd_result with people screened, months and itemized costs.
#' @export
recruitment_plan <- function(n_total = 128, sites = 8, screen_rate = 2,
                             screen_failure = 0, startup_months = 2, followup_months = 6,
                             cost_site = 10000, cost_screen = 250, cost_patient = 5000,
                             currency = "BRL") {
  spec <- as.list(environment())
  integer_count(n_total, "n_total")
  integer_count(sites, "sites")
  scalar(screen_rate, "screen_rate", 0, Inf)
  unit_fraction(screen_failure, "screen_failure")
  for (key in c("startup_months", "followup_months", "cost_site", "cost_screen", "cost_patient")) {
    scalar(spec[[key]], key, -Inf, Inf)
    if (spec[[key]] < 0) fail(paste(key, "must be nonnegative"))
  }
  if (!is.character(currency) || length(currency) != 1 || !currency %in% c("BRL","USD","EUR"))
    fail("currency must be BRL, USD or EUR")
  screens <- ceiling(n_total / (1 - screen_failure))
  if (screens > n_total && 1 - n_total/(screens - 1) >= screen_failure) screens <- screens - 1
  integer_count(screens, "screened")
  months <- screens / sites / screen_rate
  scalar(months, "recruitment duration", 0, Inf)
  costs <- c(sites * cost_site, screens * cost_screen, n_total * cost_patient)
  if (!is.finite(sum(costs)) || !is.finite(startup_months + months + followup_months))
    fail("Budget or duration exceeds supported range")
  result("Recruitment and budget", list(n_total = n_total, screened = screens,
    recruitment_months = months, total_months = startup_months + months + followup_months,
    site_cost = costs[1], screening_cost = costs[2], participant_cost = costs[3],
    total_cost = sum(costs), currency = currency), spec, "base", "Constant screening throughput",
    c("Simultaneous site activation, mean screening yield, no post-randomization losses",
      "Costs cover site activation, screening and participants only. No currency conversion."))
}

planning_methods <- function() {
  list(ancova_design = ancova_design, binary_ni_design = binary_ni_design,
       cluster_design = cluster_design, recruitment_plan = recruitment_plan)
}

run_study_plan <- function(workflow, args) {
  fn <- planning_methods()[[workflow]]
  x <- do.call(fn, args[names(formals(fn))])
  if (isTRUE(args$include_operations)) {
    ops <- args[setdiff(names(formals(recruitment_plan)), "n_total")]
    budget <- do.call(recruitment_plan, c(list(n_total = x$data$n_total), ops))
    x$data <- c(x$data, budget$data[setdiff(names(budget$data), "n_total")])
    x$specification$operations <- budget$specification
    x$provenance$assumptions <- c(x$provenance$assumptions, budget$provenance$assumptions)
  }
  x
}
