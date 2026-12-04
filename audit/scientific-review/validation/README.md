# Validation evidence

The target was the local working tree and the already running read-only Docker Compose service on 4 December 2026. Image identity, R and dependency versions, the base commit and local/source/installed UI hash comparisons are in [runtime.txt](runtime.txt). The audited engine sources and redesigned application assets matched the corresponding files in the image. All 112 package versions in the lockfile matched the running image. [Dependency comparison](dependency-lock.csv)

No fresh image rebuild was performed. The test scripts introduced for this audit are confined to this directory.

## Executed evidence

| Check | Evidence |
|---|---|
| Repository R testthat regression suite, including Shiny initialization and frozen result tests | [regression.log](regression.log). Existing tests executed as installed and unmodified. |
| Independent formulas, exact binomial enumeration, domain tests, independent simulation and same-build repeatability | [numerical.R](numerical.R), [matrix](../04_NUMERICAL_VALIDATION_MATRIX.csv) and [numerical.log](numerical.log). The matrix records the evidence level and absolute tolerance per fixture. |
| Thirty catalog examples and four extension scripts | [examples.R](examples.R), [examples.csv](examples.csv) and [examples.log](examples.log). Execution is a smoke check. See the [module review](../03_MODULE_BY_MODULE_REVIEW.md#example-by-example-scientific-review) for clinical and numerical interpretation. |
| Browser runtime workflows | [browser.py](browser.py) and [browser.json](browser.json). Independent probes exercised all modules, calculated results, cancellation, failure, state changes, reports and exports. A probe that detects contradictory text records successful reproduction. |
| Real browser zoom | [zoom.py](zoom.py) and [browser-real-zoom.json](browser-real-zoom.json). Chromium's own tabs.setZoom API set and confirmed each browser zoom. Settled viewport widths were checked at each level. |
| Transient resize and imported design context | [context.py](context.py), [layout-settle.json](layout-settle.json), [context.json](context.json). These address conditions different from the settled zoom checks. |
| Automated accessibility | [accessibility.py](accessibility.py) and [accessibility.json](accessibility.json). Axe-core 4.10.3 checked all 14 default screens and recorded a common serious ARIA rule violation. Incomplete results require human evaluation. |
| Repository browser suites | [summary](repository-browser-summary.txt) and per-suite logs. Product passed all 16 checks. Smoke stopped at an overflow assertion. Method and improvements stopped at their first axe violation. The suite copies wrote temporary artifacts outside the production checkout. |
| Export validation | [exports.py](exports.py), [exports.json](exports.json), generated report/guide samples and replay artifacts. Verified baseline replay and scenario bundle member MD5 checks. Archived file hashes support evidence integrity only. |

## Rerun

From the repository root with the audited Docker environment active:

```bash
docker compose exec -T opentrialdesign Rscript -e 'testthat::test_package("OpenTrialDesign", reporter="summary")'
docker compose exec -T opentrialdesign Rscript - /tmp/audit-numerical.csv < audit/scientific-review/validation/numerical.R
docker compose exec -T opentrialdesign cat /tmp/audit-numerical.csv
docker compose exec -T opentrialdesign Rscript - /tmp/audit-examples.csv < audit/scientific-review/validation/examples.R
docker compose exec -T opentrialdesign cat /tmp/audit-examples.csv
```

The Python probes require Playwright and a Chromium executable. Set `OTD_APP_URL` for another local port and `OTD_AUDIT_OUT` to a separate directory if you want to retain the original audit evidence. Set `CHROMIUM_PATH` when using a nondefault browser binary. `zoom.py` requires full Chromium with unpacked-extension support. `accessibility.py` also requires `AXE_CORE_PATH` pointing to axe-core 4.10.3. Run `browser.py` before `context.py` to generate the replay fixture. `exports.py` reads the evidence files next to it.

## Limits and independence

The independent equations and generators were authored for this audit. Normal power still uses base R distribution primitives. The sequential quadrature takes boundaries from the project and independently checks the probabilities they imply. The integer sequential verification is structural under the native planning approximation. The outer adaptive model was checked against a no-resizing special case and one resizing null, not an independently coded resizing policy across all interim data. For non-PH simulation, the reference used independent inverse cumulative hazards and a manual logrank statistic, with a stated recruitment and assignment approximation. Matrix tolerances separate deterministic reference agreement, finite-sample calibration screening, four pooled Monte Carlo standard errors and structural invariants. Failing a scientific tolerance does not on its own establish a coding defect.

Other operating systems, browsers and parallel runs, licensed commercial numerical comparisons, deliberate memory exhaustion, adaptive operational deviations, qualification against a real protocol, and independent human review were not executed. The documented capabilities comparison used primary sources. No software qualification, regulatory acceptance or accessibility compliance is asserted.
