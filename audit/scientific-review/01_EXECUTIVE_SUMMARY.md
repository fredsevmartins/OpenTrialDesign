# OpenTrialDesign scientific audit

**Verdict as of 4 December 2026.** OpenTrialDesign is suitable for exploratory pharmaceutical planning under the assumptions documented here. A biostatistician can use it for initial two-arm sizing, simple event-budget feasibility and exploratory interim design work. It should not be the sole basis for a confirmatory protocol, target enrollment, or monitoring decision.

The audited Docker image matched the local working sources, including the redesigned Shiny application. The repository testthat suite passed and all 34 catalog and extension fixtures executed. The independent numerical matrix contains 77 rows. Seventy-one passed, four failed the stated criterion, and two were not executed. The four failures concern two finite-sample binary calibration thresholds, fractional native adaptive enrollment, and an integer-allocation efficiency case. These answer different questions and are not four implementation errors.

## Findings most likely to affect a decision

| Finding | Evidence | Consequence |
|---|---|---|
| Nominal binary-score alpha can be materially off | At nominal 5%, exact enumeration found 5.69% rejection with 50 participants per arm and a 50% common response rate. A sparse case was markedly conservative. | Independently calibrate the actual test over the expected range of common response rates. |
| Dashboard title and result can refer to different designs | A project that replayed to total N=52 appeared in the header while the working dashboard still displayed N=128. | Verify project identity before attributing or exporting a result. |
| Fisher review descriptions conflict | The scientific review simultaneously presented score-assumption wording and conditional Fisher as the analysis. | Confirm the executed test in the replay parameters and result provenance. |
| Adaptive simulation does not always produce implementable patient counts | Of 50,000 native terminal runs across the two default scenarios, 8,712 did not yield an even-integer total consistent with equal allocation. | Independently specify and evaluate a block-rounded clinical rule. |
| Survival planning outputs are continuous | The default analytical calculation independently reproduced 246.787 events and 394.284 expected enrollment. | Translate estimates to an integer, calendar-constrained design and simulate that design before relying on it. |

All 14 screens were exercised in Chromium. Their settled layouts passed at actual browser zoom levels of 80%, 100% and 125%. A separate resize probe reproduced temporary dashboard overflow. Automated accessibility checks found prohibited ARIA attributes on decorative icons in all 14 default screens. The audit verified job states and cancellation, replay, CSV and bundle export, and HTML/PDF report generation. Clinical usability, other browser and platform builds, and independent human scientific qualification remain unverified.

## Audit map

| Deliverable | Contents |
|---|---|
| [Statistical methods](02_STATISTICAL_METHODS_AUDIT.md) and [module review](03_MODULE_BY_MODULE_REVIEW.md) | Method assumptions, implementation chain and all examples |
| [Numerical matrix](04_NUMERICAL_VALIDATION_MATRIX.csv) and [execution evidence](validation/README.md) | Independent reference scripts, results and runtime evidence |
| [Clinical applicability](05_CLINICAL_APPLICABILITY.md) and [regulatory gaps](06_REGULATORY_GAP_ANALYSIS.md) | Use cases and guidance status |
| [Competitive benchmark](07_COMPETITIVE_BENCHMARK.md) and [scientific UX](08_SCIENTIFIC_UX_REVIEW.md) | Documented comparisons and browser observations |
| [Findings register](09_FINDINGS_REGISTER.csv), [coverage](10_METHODOLOGICAL_COVERAGE.md), and [roadmap](11_PRIORITIZED_DEVELOPMENT_ROADMAP.md) | Severity, evidence, acceptance criteria and investment priorities |
| [Final verdict and scores](12_FINAL_SCIENTIFIC_VERDICT.md) and [references](13_REFERENCES.md) | Evidence-based classification and sources |
