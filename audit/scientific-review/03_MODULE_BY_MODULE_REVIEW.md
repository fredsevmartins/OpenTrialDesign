# Module-by-module review

This table traces the app from configuration through validation, execution, interpretation, and the downstream artifact. Findings IDs refer to the [register](09_FINDINGS_REGISTER.csv). Results from the numerical matrix apply to the stated fixtures.

| Module | Input, validation and engine | Output, interpretation and downstream disposition | Audit judgment |
|---|---|---|---|
| 01 Dashboard | Live fixed parameter values → `trial_spec()` → `sample_size()` and `trial_power()`. Job badge reflects worker status. | Design and arm/total/power estimates are live. Session project titles and job status are separate sources. Export of a result requires an executed snapshot. | Runtime default indicators and plot passed. Opening another project can make the global header appear to describe the working estimates. Explicit context is needed. A01, A13. |
| 02 Design configuration | Normal mean or Bernoulli, signed difference, nuisance SD or control rate, alpha, power and shared enrollment. Validates probability bounds and direction. | Fixed-design summary and scientific review show a two-arm, independent equal-allocation design. Calculate creates two snapshots for sizing and power at the entered enrollment. | Scientifically coherent parameterization in scope. Population, endpoint timing, intercurrent-event strategy and clinical effect justification are external. A08. |
| 03 Sample size and power | Forecast inputs → `fixed_sample_size` and `fixed_power` projects → base stats. Adjacent integer sizes checked during sizing. | Frozen KPI, curve and technical details. Curve recalculates power from the frozen spec. The separately entered enrollment only affects the power evaluation. Both results can be reported/exported separately. | Default, extreme and signed normal checks passed in the matrix. Exact finite-sample binary performance can diverge from analytical design. Invalid blank field preserved stale result and raised a visible error. A02, A03. |
| 04 Group sequential | Information vector, engine, spending, upper alpha, futility; separate normal inputs for rpact integer enrollment. Strict look ordering and final fraction one. | Engine-native boundaries/spending and separate rpact enrollment result. R API has crossing probabilities and conditional power. The integer CSV prioritizes the stage plan. | Two-look error criterion passed in both engines with rule-specific interpretation. Subject-level assumptions and future information remain unverified. A06, A09. |
| 05 Adaptive designs | Stage-one enrollment, planned total, stage-two bounds, target conditional power and shared normal inputs → inverse-normal rpact. Input parity and consistency checked. | Null and alternative results, exact MC intervals, expected enrollment and rpact raw information. Portable project with settings and seed. | Point-null and fixed-stage special case supported. Actual integer, workflow and interim governance limitations remain. A04. |
| 06 Survival studies | HR <1 for planning, control median, accrual, follow-up, dropout, alpha and target. Simulation can compare equality null or alternative and accepts an optional event target capped at enrollment. | Native continuous events/enrollment and planned duration, model survival curves, Monte Carlo logrank estimate, actual mean events/calendar end and attainment. | Default analytical estimates and selected independent simulations agree. Native fractional requirements need translation into an executable plan. Underpowered with sparse events or model misspecification. A05. |
| 07 Non-PH survival | Positive hazards matched to time intervals, allocation blocks, accrual and target; native rpact event-driven lower-tail logrank. | Piecewise model curves, point equality and alternative OC, timing and enrollment mean intervals. Missing-target runs abort rather than dropping trials. | Selected delayed and crossing scenarios agreed with an independent approximation to operational scheduling. Completion implies 100% attainment in-sample, by construction. A07. |
| 08 Margins and allocation | Parallel normal superiority, signed NI or TOST, SD, ratio, clinical margins and explicit sizes. Domain checks prohibit impossible sizing alternatives. | Native rejection or power with realized enrollment, hypothesis illustration, and simulation at explicit sizes for named boundary nulls and alternatives. | Numerical reference agrees in tested cases. Some returned integer plans are larger than necessary. Clinical NI justification and active-control evidence are external. A08, A10. |
| 09 Monte Carlo | Shared fixed design/enrollment, null toggle, explicit score or Fisher for binary, replications and seed → `callr` isolated execution → pooled t or binary test. | Rejection denominator, estimate, MCSE, exact interval and status. Cancellation discards partial results. Project captures actual test and seed. | Determinism, cancellation and failure status exercised. Scientific review mixes generic score wording with Fisher. No replication precision target or resource budget by enrollment. A03, A11. |
| 10 Scenario comparison | Unique effect/power grid, optional simulation at fixed enrollment, scenario null flag and incremented seeds. Limit 36 rows and 100,000 summed replications in app. | Power/sample-size plots or simulated rejection heatmap, table, CSV and per-row projects. Warnings acknowledge marginal uncertainty. | Equal-null effect/power grid can graph Monte Carlo noise as design variation. Shared Fisher selection is not used by the batch and the binary count banner can follow the wrong null toggle. A12. |
| 11 Projects and exports | Versioned JSON validated for allowed workflow and parameter shape; domain validated when executing. Schema accepts replay in the current engine. | Separate open, execute and select result. Project JSON stores inputs; CSV flattens; ZIP includes RDS, provenance, report optionally, and checksums. | Replay and browser CSV verified. Exact runtime and source identity need stronger binding. CSV alone omits structures, intervals and provenance. A09, A14. |
| 12 Scientific reporting | Selected frozen result and HTML/PDF format → R Markdown on installed Pandoc/LaTeX. | Methods, workflow specification, raw output, versions and replay metadata. Shared selected source affects exports. | HTML and PDF generated in browser. Scientific output needs workflow-specific interpretation and explicit precision/decision labels for protocol review. A15. |
| 13 Example library | Catalog query and selected ID → explicit synthetic case in `run_example()`; four extension scripts outside the 30-item Shiny catalog. | Named assumptions, execution result, provenance and portable example reference. | All 34 fixtures executed. Clinical assumptions are synthetic and example coverage overlaps across related cases. See example-by-example notes. A16. |
| 14 User guide | Installed rendered guide and runtime capabilities. No calculation. | Describes current methods, risks, replay, diagnostics and verification scope. | Download verified. The phrase “exact estimand” should refer to a complete clinical estimand or be narrowed to the contrast. A08, A19. |

## Example-by-example scientific review

All TD IDs and four extension scripts executed on the pinned Docker build. Numerical agreement is asserted only where a comparable case appears in the [matrix](04_NUMERICAL_VALIDATION_MATRIX.csv). Example output is teaching evidence. No external acceptance baselines or protocol provenance are supplied for these IDs. [Catalog](../../inst/examples/catalog.csv) · [Executed example evidence](validation/examples.csv)

| ID | Coverage and realism |
|---|---|
| TD-001 | Reference two-arm normal sizing. Good numerical smoke case with abstract units. |
| TD-002 | Checks the upper-tail formulation. Same effect and model as TD-001. |
| TD-003 | Mirrors TD-002 under sign reversal. Good direction check, limited clinical diversity. |
| TD-004 | Target power sensitivity with the same nuisance assumptions. |
| TD-005 | Fixed-n assessment at the TD-001 scale. Useful regression pair without additional assumptions. |
| TD-006 | Moderate common risks and positive difference. Score planning fixture, no finite-sample guarantee. |
| TD-007 | Negative response difference and lower-tail rule. Reasonable direction exercise. |
| TD-008 | Evaluates power at 180 per arm. Close relative of TD-006, useful for distinguishing configured n from sizing. |
| TD-009 | Canonical three looks. Tests vector handling without a real calendar or estimator. |
| TD-010 | gsDesign Pocock illustration. Extends spending choice, not endpoint scope. |
| TD-011 | rpact OF. Demonstrates the alternative engine, not equality of methods. |
| TD-012 | rpact Pocock. Same core design as TD-011 with spending changed. |
| TD-013 | Binding futility. Operational adherence is required. |
| TD-014 | Nonbinding counterpart. Useful contrast between nominal control and performance with futility implemented. |
| TD-015 | rpact nonbinding beta spending. Useful engine-specific case. |
| TD-016 | Interim Z example. Future design drift is assumed, not estimated by the trial. |
| TD-017 | Canonical zero-drift reference. No endpoint-level recruitment or model uncertainty. |
| TD-018 | Canonical null simulation and uncertainty. Small execution counts are smoke checks. |
| TD-019 | Native design-drift simulation. Shared native design with analytical reference limits independence. |
| TD-020 | Narrow inverse-normal resizing. Rapid independent outcomes and known planning variance pattern are idealizations. |
| TD-021 | Lower maximum stage two. Useful operational sensitivity without an integer implementation rule. |
| TD-022 | Exponential PH starting model. Real oncology hazards often depart from this shape. |
| TD-023 | Independent exponential dropout stress. Does not model informative withdrawal. |
| TD-024 | Longer follow-up. Useful milestone sensitivity without site variation. |
| TD-025 | Survival power at a fixed calendar cap. The example HR and accrual are synthetic. |
| TD-026 | Equality null counterpart. Useful type I error check under one censoring pattern. |
| TD-027 | Event-driven with fallback cutoff and dropout. One target-attainment case, useful for distinction from nonstop accrual. |
| TD-028 | Score empirical power under moderate risks. Overlaps TD-006 and complements its analytical power. |
| TD-029 | Score equality-null case at one common risk. Insufficient for a nuisance-parameter calibration claim. |
| TD-030 | Simulated pooled t power. Useful link to the exact normal model. |
| EXT-001 | Unequal-allocation normal NI. Educational margin only. |
| EXT-002 | Parallel-design exact TOST. Does not demonstrate PK bioequivalence or crossover design. |
| EXT-003 | Piecewise non-PH logrank. Conveys crossing/delay risk without establishing a general non-PH estimand. |
| EXT-004 | Sparse conditional Fisher analysis. Establishes a different analysis choice, no exact sizing. |
