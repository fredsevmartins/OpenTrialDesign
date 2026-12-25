# Verification protocol for OpenTrialDesign 0.5.2

The checks below use synthetic data. Their purpose is to detect numerical,
integration and deployment regressions. An independent statistical reviewer
must still decide whether the model, estimand and decision rule fit a protocol.

## Reproduce the checks

Use a clean checkout so new results in `validation/` are separate from prior
evidence. Restore dependencies with `Rscript scripts/install-product.R` and run
`Rscript scripts/start-product.R --test`. From R at the repository root run

```r
source("scripts/product-library.R")
activate_product_library()
source("scripts/run-examples.R")
source("scripts/scientific-reference.R")
source("scripts/product-scientific-reference.R")
source("scripts/stress-validation.R")
source("scripts/method-reference.R")
source("scripts/advanced-reference.R")
source("scripts/verify-binary-planning.R")
```

The first script executes all 30 examples. Retain the CSV files alongside the
commit ID, `renv.lock` and `sessionInfo()`. Inspect both `within_screen` and
`release_gate` in the stress table. Diagnostic cases can show real departures
from nominal risk even when all required release checks pass.

## Advanced numerical comparisons

The advanced script saves 116 comparisons in `validation/advanced-reference.csv`.
The tolerances are defined in the script before calculating the differences.

| Method | Comparison | Acceptance |
| --- | --- | --- |
| Dunnett, two treatments | Integrate the conditional bivariate normal law of two standardized contrasts with correlation 0.5 at four alpha levels | Absolute error at most 1e-9 |
| Dunnett, 3 to 20 treatments | Draw a shared control and independent active means under the complete null for 200,000 studies per case | Familywise rejection within five theoretical Monte Carlo standard errors |
| Balanced crossover | Integrate the probability of both one-sided rejections over the residual chi-squared distribution for 16 pairs of CV and geometric mean ratio | Absolute power difference at most 1e-7 and confirm the previous balanced sample falls below target |
| Bayesian binary | Integrate treatment posterior density times control posterior CDF for 80 count and prior combinations | Absolute difference at most 1e-10 |
| Recruitment | Integrate a thinned Poisson waiting-time distribution over the study-wide lognormal rate for 12 scenarios with 50,000 simulated studies each | Deadline probability within five theoretical Monte Carlo standard errors |

Simulation tolerances apply separately to each case. They do not establish
uniform calibration. In particular, uncorrected binary score tests may exceed
nominal size. Use exact enumeration at the proposed allocation and risks.

## Interface and container

The CI workflow builds the image, verifies locked package versions, runs the
installed tests, renders a PDF and exercises Chromium with Playwright. The
planner suite verifies three languages, 16 tabs, JSON preservation, the four
advanced workflows and an actual Word export. Accessibility checks use axe-core
on selected states. Keyboard and assistive-technology testing by users remains
important.

## Review before protocol use

Record the reviewer, review date, software versions and independent calculation.
Check the estimand, direction of benefit, allocation, nuisance parameters,
multiplicity, missingness, stopping rules and simulation precision. Document
any disagreement and resolve it before relying on the result. Do not treat
the automated evidence as regulatory qualification.
