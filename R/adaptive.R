balanced_stage_subjects <- function(..., stage, thetaH1, stDevH1, conditionalPower,
                                    conditionalCriticalValue, minNumberOfSubjectsPerStage,
                                    maxNumberOfSubjectsPerStage) {
  # rpact provides the stage-specific critical value for the frozen combination
  # weights. In a balanced two-arm design SE = sqrt(2*s1^2 + 2*s2^2)/sqrt(N).
  standardized <- thetaH1 / sqrt(2 * sum(stDevH1^2))
  need_z <- max(0, conditionalCriticalValue + stats::qnorm(conditionalPower))
  required <- (need_z / max(1e-12, standardized))^2
  min(maxNumberOfSubjectsPerStage[stage],
    max(minNumberOfSubjectsPerStage[stage], 2 * ceiling(required / 2)))
}

#' Simulate a two-stage adaptive inverse-normal combination test
#'
#' Uses rpact's inverse-normal design and its native conditional-power sample
#' size recalculation with balanced integer enrollment. Combination weights remain the prespecified information
#' weights even when stage-two enrollment changes. Independent normally
#' distributed stage data, equal allocation and the engine normal approximation
#' are assumed. This is a one-sided superiority procedure with no futility
#' boundary. It is not an ordinary pooled test after unblinded resizing.
#' Both equality-null and alternative scenarios are always simulated.
#' @param effect Positive alternative treatment minus control mean.
#' @param sd Common standard deviation.
#' @param stage1 Total first-stage enrollment, even integer.
#' @param planned_total Initially planned total enrollment, even integer.
#' @param min_stage2 Minimum additional stage-two enrollment, even integer.
#' @param max_stage2 Maximum additional stage-two enrollment, even integer.
#' @param target_cp Target conditional power for native rpact recalculation.
#' @param alpha One-sided type I error.
#' @param power Design target power used to define combination boundaries.
#' @param nsim Replications per scenario.
#' @param seed Integer seed.
#' @param enrollment_rule Use balanced integer stage-two enrollment or reproduce the legacy continuous rule.
#' @return An otd_result with native simulation, null/alternative MC uncertainty.
#' @export
#' @examples
#' if (requireNamespace("rpact", quietly = TRUE)) adaptive_simulation(nsim = 100)
adaptive_simulation <- function(effect = 0.5, sd = 1, stage1 = 80,
                                planned_total = 160, min_stage2 = 40,
                                max_stage2 = 240, target_cp = 0.8,
                                alpha = 0.025, power = 0.8,
                                nsim = 1000, seed = 1,
                                enrollment_rule = c("balanced_integer", "legacy_continuous")) {
  enrollment_rule <- match.arg(enrollment_rule)
  need("rpact"); scalar(effect, "effect", 0, Inf); scalar(sd, "sd", 0, Inf)
  for (name in c("stage1", "planned_total", "min_stage2", "max_stage2")) {
    x <- get(name); integer_count(x, name, 4)
    if (x %% 2 != 0) fail(paste(name, "must be even for equal allocation"))
  }
  if (planned_total <= stage1 || min_stage2 > max_stage2 ||
      planned_total-stage1 < min_stage2 || planned_total-stage1 > max_stage2)
    fail("planned enrollment and stage-two limits are inconsistent")
  scalar(target_cp, "target_cp", 0, 1); scalar(alpha, "alpha", 0, 0.5)
  scalar(power, "power", alpha, 1); integer_count(nsim, "nsim", 2)
  integer_count(seed, "seed", 0)
  spec <- list(effect = effect, sd = sd, stage1 = stage1, planned_total = planned_total,
    min_stage2 = min_stage2, max_stage2 = max_stage2, target_cp = target_cp,
    alpha = alpha, power = power, enrollment_rule = enrollment_rule, combination_information = c(stage1/planned_total, 1))
  design <- rpact::getDesignInverseNormal(kMax = 2, alpha = alpha, beta = 1-power,
    sided = 1, informationRates = spec$combination_information, typeOfDesign = "asOF")
  native <- withr::with_seed(seed, rpact::getSimulationMeans(design,
    groups = 2, normalApproximation = TRUE, alternative = c(0, effect), stDev = sd,
    thetaH0 = 0, directionUpper = TRUE, allocationRatioPlanned = 1,
    plannedSubjects = c(stage1, planned_total), conditionalPower = target_cp,
    minNumberOfSubjectsPerStage = c(stage1, min_stage2),
    maxNumberOfSubjectsPerStage = c(stage1, max_stage2),
    maxNumberOfIterations = nsim, seed = seed,
    calcSubjectsFunction = if (enrollment_rule == "balanced_integer") balanced_stage_subjects))
  raw <- rpact::getData(native)
  terminal <- raw[raw$trialStop, ]
  if (enrollment_rule == "balanced_integer" &&
      any(terminal$numberOfCumulatedSubjects %% 2 != 0 |
        (terminal$stageNumber == 1 & terminal$numberOfCumulatedSubjects != stage1) |
        (terminal$stageNumber == 2 & (terminal$numberOfCumulatedSubjects < stage1 + min_stage2 |
          terminal$numberOfCumulatedSubjects > stage1 + max_stage2)))) {
    fail("rpact returned enrollment outside the balanced operational rule", "otd_engine_error")
  }
  totals <- lapply(c(0, effect), function(a) {
    values <- terminal$numberOfCumulatedSubjects[terminal$alternative == a]
    if (length(values) != nsim) fail("unexpected rpact terminal replication count", "otd_engine_error")
    values
  })
  means <- lapply(totals, mc_mean)
  p <- as.numeric(native$overallReject)
  if (length(p) != 2 || any(!is.finite(p))) fail("unexpected rpact simulation output", "otd_engine_error")
  counts <- round(p * nsim)
  if (any(abs(p * nsim-counts) > 1e-6)) fail("rpact rejection output incompatible with replication count", "otd_engine_error")
  cis <- vapply(counts, function(k) unname(stats::binom.test(k, nsim)$conf.int), numeric(2))
  summary <- data.frame(scenario = c("equality null", "alternative"),
    effect = c(0, effect), nsim = nsim, rejections = counts, estimate = p,
    mcse = sqrt(p*(1-p)/nsim), lower = cis[1,], upper = cis[2,],
    expected_n = vapply(means, function(x) x["estimate"], numeric(1)),
    expected_n_mcse = vapply(means, function(x) x["mcse"], numeric(1)),
    expected_n_lower = vapply(means, function(x) x["lower"], numeric(1)),
    expected_n_upper = vapply(means, function(x) x["upper"], numeric(1)))
  continued <- lapply(totals, function(n) n[n > stage1] - stage1)
  summary$stage_one_n <- stage1
  summary$stage_two_continued <- lengths(continued)
  summary$stage_two_mean_if_continued <- vapply(continued, function(n) if (length(n)) mean(n) else NA_real_, numeric(1))
  summary$maximum_realized_n <- vapply(totals, max, numeric(1))
  summary$adapted_count <- vapply(continued, function(n) sum(n != planned_total - stage1), integer(1))
  summary$adaptation_rate <- summary$adapted_count / nsim
  adaptation_ci <- vapply(summary$adapted_count, function(k) stats::binom.test(k, nsim)$conf.int, numeric(2))
  summary$adaptation_lower <- adaptation_ci[1, ]
  summary$adaptation_upper <- adaptation_ci[2, ]
  result("adaptive inverse normal simulation", list(summary = summary, native = native,
    design = design), spec, "rpact", paste("native inverse-normal combination test with conditional-power resizing;",
      if (enrollment_rule == "balanced_integer") "balanced integer stage two" else "legacy continuous stage two"),
    c("one-sided positive mean effect; independent normal stage data",
      "prespecified inverse-normal combination weights; equal allocation",
      "no futility rule; bounded stage-two enrollment; exact binomial 95% rejection intervals",
      "expected enrollment: approximate t-based 95% Monte Carlo interval",
      if (enrollment_rule == "balanced_integer")
        "stage-two size is rounded up to a complete two-person block before analysis, subject to the prespecified bounds"
      else "historical fractional effective sizes do not define operational enrollment"), seed)
}
