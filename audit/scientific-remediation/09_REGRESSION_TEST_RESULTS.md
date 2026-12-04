# Regression results

| Check | Result and evidence |
|---|---|
| Docker build, startup and installed Shiny app | Build succeeded. Local Compose service healthy with an HTTP 200 on port 3838. [Build](validation/docker-build.log) · [Runtime](validation/runtime.txt) |
| Full installed R regression suite | Passed, including legacy replay and new project, allocation, method-label and bundle tests. [R results](validation/regression.log) |
| Original independent numerical suite | Ran the historical script unchanged. 73 pass, two fail the original score calibration criterion, two not executed. Adaptive integer enrollment and the smaller allocation case both changed from fail to pass. [Matrix](05_NUMERICAL_REVALIDATION_MATRIX.csv) |
| Targeted numeric tests | 2,470 binary null grid cases and 24 independent adaptive checks executed. [Binary](06_BINARY_CALIBRATION_STUDY.md) · [Adaptive](07_ADAPTIVE_ENROLLMENT_VALIDATION.md) |
| Examples | All 30 catalog examples and four extension fixtures executed successfully. [Example run](validation/examples.csv) |
| Existing browser suite | All four scripts passed with no changes to assertions. Includes simulation and cancellation, project replay and CSV/bundle export, HTML and PDF reports, and populated layouts. [Exit status](validation/browser-regression-status.txt) |
| Scientific UX and project integrity | Targeted working/import context, report identity, resize and scenario plotting checks passed. [Project/resize](validation/project-browser.json) · [Scenario](validation/scenario-browser.json) |
| Responsiveness and accessibility | 42 settled checks at actual Chromium zoom settings of 80%, 100%, and 125%. Independent axe run recorded zero violations across the 14 default screens for the rules evaluated. This is not a full accessibility conformance audit. [Zoom](validation/browser-real-zoom.json) · [Axe](validation/accessibility.json) |
| Previously unexecuted tests | U-AD and U-LONG remain not executed as scientific studies. The schema rejects the unsupported model inputs and workflows. [Scope logs](validation/scope-probes.log) |

The [historical checksum verification](validation/historical-audit-integrity.log) confirms the audit deliverables and evidence were unchanged. The remediation directory is excluded from distribution and Docker build context.

## Rerun

Build and start with `docker compose up --build -d`. Use the historical [numerical script](../scientific-review/validation/numerical.R) and [example script](../scientific-review/validation/examples.R) with `docker compose exec -T opentrialdesign Rscript - /tmp/output.csv`, passing the script on standard input and copying its output into a separate directory. Run the package suite with `testthat::test_package("OpenTrialDesign")` inside the container. Browser probes accept `CHROMIUM_PATH` and `OTD_APP_URL`. Existing browser scripts were run from temporary copies so they did not overwrite historical evidence.
