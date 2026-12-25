# Cross-check package calculations with different numerical formulations.
library(OpenTrialDesign)
dir.create("validation", showWarnings = FALSE)
checks <- list()
record <- function(method, case, ref, observed, tolerance) {
  checks[[length(checks) + 1L]] <<- data.frame(method, case, ref, observed, tolerance,
    passed = is.finite(observed) && abs(observed - ref) <= tolerance)
}

# For two treatments integrate conditional on the first contrast, not the control.
for (alpha in c(.001, .01, .025, .05)) {
  z <- dunnett_design(2, alpha = alpha)$data$critical_z
  prob <- integrate(function(x) dnorm(x) * pnorm((z - .5*x)/sqrt(.75)),
    -Inf, z, rel.tol = 1e-11)$value
  record("Dunnett bivariate normal", paste("alpha", alpha), alpha, 1-prob, 1e-9)
}
# Simulate the maximum under the complete null using independent arm means.
B <- 200000L
for (k in c(3, 5, 10, 20)) {
  design <- dunnett_design(k)$data
  set.seed(6100L + k)
  control <- rnorm(B)
  maximum <- rep(-Inf, B)
  for (arm in seq_len(k)) maximum <- pmax(maximum, rnorm(B))
  fwer <- mean((maximum-control)/sqrt(2) >= design$critical_z)
  record("Dunnett null simulation", paste(k, "treatments"), .025, fwer,
    5 * sqrt(.025 * .975 / B))
}

# Integrate the conditional TOST acceptance probability over residual variance.
# Under the complete balanced AB/BA model, log ratio SE = sigma * sqrt(2/N).
be_power <- function(n, cv, ratio) {
  df <- n - 2
  se <- sqrt(log1p(cv^2)*2/n)
  offset <- qt(.95, df)
  integrand <- function(q) {
    half <- offset * sqrt(q / df)
    hi <- (log(1.25) - log(ratio))/se - half
    lo <- (log(.8) - log(ratio))/se + half
    pmax(0, pnorm(hi) - pnorm(lo)) * dchisq(q, df)
  }
  upper <- min(df * (log(1.25/.8) / (2*se*offset))^2, qchisq(1-1e-13, df))
  integrate(integrand, 0, upper, rel.tol = 1e-10)$value
}
for (cv in c(.1, .2, .35, .5)) for (ratio in c(.9, .95, 1, 1.1)) {
  d <- crossover_be(cv, ratio)$data
  case <- paste(cv, ratio, d$n_total)
  p <- be_power(d$n_total, cv, ratio)
  record("AB/BA integrated power", case, p, d$achieved_power, 1e-7)
  stopifnot(p >= .8, d$n_total == 4 || be_power(d$n_total-2, cv, ratio) < .8)
}

# Compare the finite sum to integration of posterior density times the other CDF.
for (a in c(1, 3)) for (b in c(1, 5)) for (control in c(0, 3, 7, 10))
  for (treatment in c(0, 1, 4, 9, 10)) {
    d <- bayesian_binary(10, control, 10, treatment, a, b)$data
    p <- integrate(function(x) dbeta(x, treatment+a, 10-treatment+b) *
      pbeta(x, control+a, 10-control+b), 0, 1, rel.tol = 1e-10)$value
    record("Beta posterior integration", paste(a,b,control,treatment), p,
      d$superiority_probability, 1e-10)
  }

# Poisson thinning gives a gamma waiting time conditional on the rate multiplier.
# Integrate over the latent standard normal to include rate uncertainty.
for (cv in c(0, .25, .6)) for (failure in c(0, .2, .4, .6)) {
  scale <- sqrt(log1p(cv^2))
  deadline <- 8 + 8/(1-failure)
  p <- integrate(function(z) dnorm(z) * pgamma(deadline-8, 128,
    rate = 16 * (1-failure) * exp(scale*z - scale^2/2)), -10, 10, rel.tol=1e-10)$value
  d <- recruitment_simulation(screen_failure=failure, rate_cv=cv,
    deadline_months=deadline, nsim=50000, seed=6200)$data
  record("Recruitment mixture", paste(cv,failure), p, d$deadline_probability,
    5 * sqrt(p*(1-p)/d$nsim))
}
out <- do.call(rbind, checks)
write.csv(out, "validation/advanced-reference.csv", row.names = FALSE)
print(table(out$method, out$passed))
stopifnot(all(out$passed))
