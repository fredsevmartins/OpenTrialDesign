#' Plan balanced comparisons against a shared control
#'
#' Single-step one-sided Dunnett z design for independent normal arms with
#' known common SD. Targets marginal power per comparison.
#' @param treatments Number of active arms, from two to twenty.
#' @param effect Positive mean difference versus control for each active arm.
#' @param sd Known standard deviation.
#' @param alpha One-sided familywise error rate.
#' @param power Marginal power target.
#' @return An otd_result with the common critical value and integer allocation.
#' @export
dunnett_design <- function(treatments = 3, effect = .5, sd = 1, alpha = .025, power = .8) {
  spec <- as.list(environment())
  integer_count(treatments, "treatments", 2)
  if (treatments > 20) fail("Use at most 20 treatments")
  check_target(alpha, power)
  if (alpha < 1e-6) fail("Minimum supported familywise alpha is 0.000001")
  scalar(effect, "effect", 0, Inf)
  scalar(sd, "sd", 0, Inf)
  # Conditional on the shared standardized control, the treatment means
  # are independent. The resulting contrasts have pairwise correlation 1/2.
  family_error <- function(z) {
    integrand <- function(control) {
      log_cdf <- stats::pnorm(sqrt(2)*z + control, log.p = TRUE)
      stats::dnorm(control) * (-expm1(treatments * log_cdf))
    }
    stats::integrate(integrand, -12, 12, abs.tol = 1e-13, rel.tol = 1e-10)$value
  }
  critical <- stats::uniroot(function(z) family_error(z) - alpha,
    c(0, stats::qnorm(alpha/treatments, lower.tail = FALSE) + .01), tol = 1e-11)$root
  prob <- function(n) stats::pnorm(sqrt(n / 2) * effect / sd - critical)
  d <- plan_integer(prob, 2, power, floor((.Machine$integer.max-1)/(1+treatments)))
  d$n_per_arm <- d$units_per_arm
  d$n_total <- (1+treatments)*d$n_per_arm
  d$critical_z <- critical
  d$familywise_error <- family_error(critical)
  result("Dunnett sample size", d, spec, "stats", "Single-step one-sided Dunnett z comparisons",
    c("Independent normal arms, equal allocation and known common SD",
      "One shared control. One-sided familywise alpha across active arms.",
      "Power is marginal per comparison, not joint power."))
}

#' Plan a balanced two-sequence bioequivalence crossover
#'
#' Exact pooled log-scale TOST power for the standard two-period AB/BA design.
#' @param cv Within-participant coefficient of variation as a fraction.
#' @param ratio Assumed geometric mean ratio test over reference.
#' @param lower,upper Prespecified ratio limits.
#' @param alpha Significance level for each one-sided test.
#' @param power Target probability of declaring equivalence.
#' @return An otd_result with evaluable participants per sequence and in total.
#' @export
crossover_be <- function(cv = .2, ratio = .95, lower = .8, upper = 1.25,
                         alpha = .05, power = .8) {
  spec <- as.list(environment())
  check_target(alpha, power)
  scalar(cv, "cv", 0, Inf)
  scalar(lower, "lower", 0, 1)
  scalar(upper, "upper", 1, Inf)
  scalar(ratio, "ratio", lower, upper)
  need("PowerTOST")
  prob <- function(n) {
    value <- PowerTOST::power.TOST(alpha = alpha, logscale = TRUE, theta0 = ratio,
      theta1 = lower, theta2 = upper, CV = cv, n = 2*n, design = "2x2", method = "exact")
    if (!is.finite(value) || value < 0 || value > 1) fail("Invalid PowerTOST result")
    value
  }
  d <- plan_integer(prob, 2, power, 50000)
  d$n_per_sequence <- d$units_per_arm
  d$n_total <- 2*d$n_per_sequence
  d$confidence_level <- 1 - 2*alpha
  result("Crossover bioequivalence", d, spec, "PowerTOST", "Exact log-scale TOST for AB/BA",
    c("Two periods with complete paired outcomes and equal sequence counts",
      "Common within-participant CV, adequate washout and no carryover",
      "Justify the equivalence limits for the endpoint and jurisdiction."))
}

#' Compare two binary arms using independent beta priors
#'
#' Summarizes observed aggregate counts. The posterior probability of strict
#' superiority is computed by a finite beta-function sum for integer shapes.
#' @param control_n,treatment_n Observations per arm, up to one million.
#' @param control_events,treatment_events Numbers of favorable responses.
#' @param prior_a,prior_b Positive integer shapes of the common prior for each arm.
#' @param threshold Prespecified posterior decision threshold above one half.
#' @return An otd_result with posterior means, marginal intervals and decision.
#' @export
bayesian_binary <- function(control_n = 100, control_events = 30, treatment_n = 100,
                            treatment_events = 45, prior_a = 1, prior_b = 1, threshold = .975) {
  spec <- as.list(environment())
  for (key in setdiff(names(spec), "threshold")) {
    integer_count(spec[[key]], key, if (endsWith(key, "_events")) 0 else 1)
    if (spec[[key]] > 1e6) fail(paste(key, "exceeds one million"))
  }
  if (control_events > control_n || treatment_events > treatment_n)
    fail("Response counts cannot exceed arm sizes")
  scalar(threshold, "threshold", .5, 1)
  a <- prior_a + c(control_events, treatment_events)
  b <- prior_b + c(control_n-control_events, treatment_n-treatment_events)
  i <- seq_len(a[2]) - 1
  terms <- lbeta(a[1]+i, b[1]+b[2]) - log(b[2]+i) - lbeta(1+i,b[2]) - lbeta(a[1],b[1])
  superiority <- min(1, sum(exp(terms)))
  if (a[1] == a[2] && b[1] == b[2]) superiority <- .5
  means <- a/(a+b)
  low <- stats::qbeta(.025, a, b)
  high <- stats::qbeta(.975, a, b)
  result("Bayesian binary comparison", list(control_mean = means[1], treatment_mean = means[2],
    control_lower = low[1], control_upper = high[1], treatment_lower = low[2], treatment_upper = high[2],
    posterior_difference = means[2]-means[1], superiority_probability = superiority,
    threshold = threshold, threshold_met = superiority >= threshold), spec, "stats",
    "Independent beta-binomial posterior comparison",
    c("Higher response is favorable. Independent binomial arms with a common prior specification.",
      "95% equal-tail intervals are marginal for the two response rates.",
      "The posterior threshold has no automatic frequentist error guarantee."))
}

#' Simulate time and direct cost to reach a randomized enrollment target
#'
#' A trial-wide lognormal multiplier modifies the screening rate. Conditional
#' Poisson screening and independent eligibility produce negative-binomial
#' failures and gamma waiting times for the realized number of screens.
#' @param rate_cv Coefficient of variation of the trial-wide screening intensity.
#' @param deadline_months Deadline including startup and final follow-up.
#' @param nsim Number of trials simulated, from 2 through 100000.
#' @param seed Integer random seed.
#' @inheritParams recruitment_plan
#' @return An otd_result with predictive quantiles and deadline probability.
#' @export
recruitment_simulation <- function(n_total = 128, sites = 8, screen_rate = 2,
                                   screen_failure = .2, startup_months = 2, followup_months = 6,
                                   cost_site = 10000, cost_screen = 250, cost_patient = 5000,
                                   currency = "BRL", rate_cv = .25, deadline_months = 18,
                                   nsim = 5000, seed = 2026) {
  spec <- as.list(environment())
  base <- do.call(recruitment_plan, spec[names(formals(recruitment_plan))])
  scalar(rate_cv, "rate_cv", -Inf, Inf)
  if (rate_cv < 0 || rate_cv > 5) fail("rate_cv must be between 0 and 5")
  scalar(deadline_months, "deadline_months", 0, Inf)
  integer_count(nsim, "nsim", 2)
  if (nsim > 100000) fail("Use at most 100000 replications")
  integer_count(seed, "seed", 0)
  log_var <- log1p(rate_cv^2)
  sim <- withr::with_seed(seed, {
    mult <- stats::rlnorm(nsim, -log_var/2, sqrt(log_var))
    screens <- n_total + stats::rnbinom(nsim, size = n_total, prob = 1-screen_failure)
    duration <- stats::rgamma(nsim, shape = screens, rate = sites * screen_rate * mult)
    list(months = startup_months + duration + followup_months,
         cost = sites*cost_site + n_total*cost_patient + screens*cost_screen)
  })
  if (any(!is.finite(unlist(sim)))) fail("Simulation produced non-finite values")
  q <- function(x) stats::quantile(x, c(.05,.5,.95), names = FALSE)
  times <- q(sim$months)
  costs <- q(sim$cost)
  k <- sum(sim$months <= deadline_months)
  ci <- mc_binomial(k, nsim)
  result("Recruitment uncertainty", list(nsim = nsim, n_total = n_total,
    months_p05 = times[1], months_median = times[2], months_p95 = times[3],
    cost_p05 = costs[1], cost_median = costs[2], cost_p95 = costs[3], currency = currency,
    deadline_months = deadline_months, on_time = k, deadline_probability = k/nsim,
    mcse = unname(ci["mcse"]), deadline_lower = unname(ci["lower"]), deadline_upper = unname(ci["upper"])),
    spec, "stats", "Poisson screening with trial-wide lognormal rate uncertainty",
    c(base$provenance$assumptions, "Independent eligibility with constant probability",
      "P05 and P95 are predictive quantiles. The deadline interval covers Monte Carlo uncertainty only."), seed)
}

advanced_methods <- function() {
  list(dunnett_design = dunnett_design, crossover_be = crossover_be,
       bayesian_binary = bayesian_binary, recruitment_simulation = recruitment_simulation)
}
