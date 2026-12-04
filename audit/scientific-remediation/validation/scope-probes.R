library(OpenTrialDesign)
checks <- list(
  adaptive_nonnormal = function() trial_project("adaptive_simulation", list(distribution="t")),
  adaptive_variance_drift = function() trial_project("adaptive_simulation", list(stage2_sd=2)),
  adaptive_delayed = function() trial_project("adaptive_simulation", list(outcome_delay=4)),
  longitudinal = function() trial_project("longitudinal"),
  multiple_endpoints = function() trial_project("multiple_endpoints"))
for (test in names(checks)) {
  message <- tryCatch({checks[[test]](); "accepted"}, otd_input_error = conditionMessage)
  if (identical(message, "accepted")) stop(test, " unexpectedly accepted")
  cat(test, "rejected by implemented model:", message, "\n")
}
cat("These execution probes confirm the scope blockers. U-AD and U-LONG remain NOT EXECUTED as scientific validations. A comparator simulator or protocol and acceptance criteria would be required.\n")
