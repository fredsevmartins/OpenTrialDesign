# Run from the repository root with the development package installed.
# The historical tables were produced independently of the planner.
library(OpenTrialDesign)
folder <- "audit/scientific-remediation/validation"
grid <- read.csv(file.path(folder, "binary-null.csv"))
stopifnot(nrow(grid) == 2470L)
grid$observed <- NA_real_
for (rows in split(seq_len(nrow(grid)), interaction(grid$p, grid$alpha, grid$n_per_arm))) {
  row <- grid[rows[1], ]
  spec <- trial_spec("binary", effect = if (row$p < .5) .1 else -.1,
                     p_control = row$p, alpha = row$alpha)
  rates <- result_table(binary_calibration(spec, row$n_per_arm))
  grid$observed[rows] <- rates$null_rejection[match(grid$method[rows], rates$test)]
}
error <- abs(grid$observed - grid$type_I_error)
cat("Equality-null checks:", length(error), "maximum absolute difference:", max(error), "\n")
stopifnot(all(error < 1e-10))

pairs <- read.csv(file.path(folder, "binary-power.csv"))
for (i in seq_len(nrow(pairs))) {
  row <- pairs[i, ]
  s <- trial_spec("binary", p_control = row$p0, effect = row$p1 - row$p0)
  rates <- result_table(binary_calibration(s, row$asymptotic_plan))
  n <- fisher_sample_size(s)$data$n_per_arm
  stopifnot(abs(rates$power[1] - row$enumerated_score_at_plan) < 1e-10,
            abs(rates$power[2] - row$enumerated_fisher_at_plan) < 1e-10,
            n == row$first_fisher_n_2_to_300)
  cat("Control", row$p0, "treatment", row$p1, "first Fisher n per arm", n, "\n")
}
