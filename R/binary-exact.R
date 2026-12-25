# Equal arms make the conditional distribution symmetric. For a treatment
# count t above control c, the upper Fisher tail equals P(X <= c | t+c).
# For each c the tail decreases with t. Find its rejection threshold, then
# integrate the entire rejection region against independent binomial laws.
fisher_rates <- function(spec, n) {
  control <- 0:n
  two <- spec$alternative == "two.sided"
  level <- if (two) spec$alpha / 2 else spec$alpha
  lo <- if (two) control else rep(-1, n + 1)
  hi <- rep(n + 1, n + 1)
  while (any(hi - lo > 1)) {
    i <- which(hi - lo > 1)
    mid <- floor((lo[i] + hi[i]) / 2)
    total <- mid + control[i]
    reject <- stats::phyper(control[i], total, 2*n - total, n) <= level
    hi[i[reject]] <- mid[reject]
    lo[i[!reject]] <- mid[!reject]
  }
  upper <- function(pc, pt) {
    sum(stats::dbinom(control, n, pc) * stats::pbinom(hi - 1, n, pt, lower.tail = FALSE))
  }
  rate <- function(pc, pt) switch(spec$alternative,
    greater = upper(pc, pt), less = upper(pt, pc),
    two.sided = upper(pc, pt) + upper(pt, pc))
  pc <- spec$p_control
  c(null = rate(pc, pc), power = rate(pc, pc + spec$effect))
}

check_binary_size <- function(spec, n, key) {
  check_spec(spec)
  if (spec$endpoint != "binary") fail("A binary endpoint is required")
  integer_count(n, key, 2)
  if (n > 1000) fail(paste(key, "cannot exceed 1000 per arm for enumeration"))
}

#' Enumerate binary rejection probabilities at a fixed enrollment
#'
#' Equal arms, independent binomial counts. The equality null uses the
#' specified control risk in both arms. It is not a worst-case bound.
#' @param spec A binary trial_spec object.
#' @param n_per_arm Evaluable participants per arm, from 2 to 1000.
#' @return An otd_result with score and Fisher rejection probabilities.
#' @export
binary_calibration <- function(spec, n_per_arm) {
  check_binary_size(spec, n_per_arm, "n_per_arm")
  n <- n_per_arm
  pc <- spec$p_control
  k <- 0:n
  # Rows are treatment counts, columns are control counts.
  m <- outer(k, k, "+")
  z <- outer(k, k, "-") / sqrt(m * (2*n - m) / (2*n))
  z[m == 0 | m == 2*n] <- 0
  p <- switch(spec$alternative,
    greater = stats::pnorm(z, lower.tail = FALSE),
    less = stats::pnorm(z), two.sided = 2 * stats::pnorm(-abs(z)))
  p[m == 0 | m == 2*n] <- 1
  by_treatment <- drop((p <= spec$alpha) %*% stats::dbinom(k, n, pc))
  score <- function(pt) sum(by_treatment * stats::dbinom(k, n, pt))
  fisher <- fisher_rates(spec, n)
  tab <- data.frame(test = c("score", "fisher"), n_per_arm = n,
    null_risk = pc, treatment_risk = pc + spec$effect, alpha = spec$alpha,
    null_rejection = c(score(pc), unname(fisher["null"])), target_power = spec$power,
    power = c(score(pc + spec$effect), unname(fisher["power"])))
  result("binary calibration", list(summary = tab), spec, "stats",
    "Binomial enumeration of uncorrected score and conditional Fisher tests",
    c("Equal arms with independent binomial counts",
      "Equality-null error at the specified risk only. Score error may exceed nominal alpha."))
}

#' Find the first equal-arm size attaining target Fisher power
#'
#' Checks every integer from two through max_n. Power may decrease at later
#' sizes. The two-sided test uses probability ordering with equal arm sizes.
#' @param spec A binary trial_spec object.
#' @param max_n Maximum evaluable participants per arm, from 2 to 1000.
#' @param loss Expected loss fraction in each arm, from zero to less than one.
#' @return An otd_result with enrollment, power and equality-null rejection.
#' @export
fisher_sample_size <- function(spec, max_n = 300, loss = 0) {
  check_binary_size(spec, max_n, "max_n")
  check_loss(loss)
  for (n in 2:max_n) {
    rates <- fisher_rates(spec, n)
    if (rates["power"] >= spec$power) {
      x <- result("Fisher sample size", list(n_per_arm = n, n_total = 2*n,
        achieved_power = unname(rates["power"]), null_rejection = unname(rates["null"]),
        null_risk = spec$p_control, max_n = max_n), spec, "stats",
        "Conditional Fisher exact test with unconditional binomial power",
        c("Independent binomial outcomes with equal evaluable arm sizes",
          "First qualifying integer. Recheck power if enrollment changes.",
          "Equality-null rejection evaluated at the specified control risk."))
      return(add_recruitment(x, loss))
    }
  }
  fail(paste("Fisher power target not reached through", max_n, "participants per arm"))
}
