# Scientific correction and stabilization

OpenTrialDesign is running on the rebuilt local Docker image. The correction retains all 14 modules and the current scientific scope. The original audit is unchanged, and all 19 findings have a recorded disposition. [Disposition register](04_FINDINGS_DISPOSITION.csv)

- **Project integrity:** The live working design retains its own header, indicators and chart. Imported results are attached to the replayed project and cannot carry over when another file is opened. Reports and exports identify the selected frozen result.
- **Adaptive enrollment:** The existing conditional-power rule selects feasible balanced stage-two blocks before analysis. The audit’s 8,712 fractional or unbalanced terminal totals were reproduced for the legacy rule and reduced to zero with the correction. The default null estimate remained 2.384%. Alternative rejection changed from 93.632% to 93.720% across 25,000 replications per scenario.
- **Binary calibration:** Independent enumeration confirmed that the 5.69% rejection probability at nominal 5% comes from the existing asymptotic score rule. Nothing changed in the test. The app now identifies the discrepancy and separates score planning from the selected simulation analysis.
- **Other findings:** The audited margin case now uses the feasible 21-person plan. The dashboard resize and ARIA defects were corrected, sequential bundles retain boundary and enrollment summaries, and reports explain simulation uncertainty by metric.

The full R and browser regression suites passed and all 34 examples executed. Of the original 77 validation rows, 73 passed, two retained their binary calibration failures, and two remained not executed due to unsupported clinical models. The app remains suitable for transparent exploratory use, with independent verification required for protocol-level decisions. [Regression evidence](09_REGRESSION_TEST_RESULTS.md) · [Readiness assessment](11_FINAL_SCIENTIFIC_VERDICT.md)
