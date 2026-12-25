# OpenTrialDesign

OpenTrialDesign is an R Shiny workspace for exploratory pharmaceutical trial
design, sample-size planning, and simulation of operating characteristics.
The development build **0.5.1.9002** adds shared-control comparisons,
crossover bioequivalence, Bayesian binary analysis, recruitment simulation
and Word reports. The workspace offers English, Brazilian Portuguese and Spanish.
The last release **0.5.1** added a responsive workspace with grouped sidebar navigation,
a simulation status header, expandable scientific assumptions, and results
that distinguish the current controls from the inputs used for a calculation.
The browser, R package, and command-line runner use the same statistical engine.

[Get started](#get-started) · [Modules](#modules) · [Methods](#methods) ·
[Scientific evidence](#scientific-evidence-and-limitations) ·
[Release v0.5.1](https://github.com/fredsevmartins/OpenTrialDesign/releases/tag/v0.5.1)

![OpenTrialDesign dashboard with design metrics, power curve, and quick actions for a synthetic trial.](man/figures/dashboard-v0.5.1.png)

![Sample size and power workspace with study parameters and calculated results for a synthetic normal-mean design.](man/figures/sample-size-v0.5.1.png)

## Get started

Install Docker and Docker Compose v2. From this development checkout, run
`docker compose up --build -d`. For the earlier stable release, use the following commands.

```sh
git clone --branch v0.5.1 https://github.com/fredsevmartins/OpenTrialDesign.git
cd OpenTrialDesign
docker compose up --build -d
docker compose ps
```

Open [localhost:3838](http://localhost:3838) once the service is healthy.
Open **Sample size and power** and select **Calculate design** to run the
default synthetic normal-mean example. **Projects and exports** saves JSON
projects for replay and bundles for inspection. Run `docker compose down` to
stop the service.

For a native installation, use R 4.5 or later and Pandoc. From the repository
root, run `Rscript scripts/install-product.R` followed by
`Rscript scripts/start-product.R`. The installer restores locked dependencies
into an isolated library. PDF reporting also requires LaTeX.
[Installation and operations](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/deployment/README.md) · [User guide](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/vignettes/user-guide.Rmd)

## Modules

| Sidebar section | Modules |
| --- | --- |
| Overview | Dashboard |
| Study design | Study planner, Design configuration, Sample size and power, Group sequential designs, Adaptive designs |
| Advanced methods | Advanced analyses, Survival studies, Non-PH survival, Margins and allocation |
| Simulation and analysis | Monte Carlo simulation, Scenario comparison |
| Project management | Projects and exports, Scientific reporting |
| Resources | Example library, User guide |

## Methods

| Workflow | Supported methods |
| --- | --- |
| Fixed superiority | Equal-allocation normal means using two-sample t methods, and large-sample two-proportion methods for binary endpoints. |
| Normal means and margins | Unequal allocation, superiority, directional noninferiority, and parallel two one-sided tests (TOST) for equivalence. |
| Group sequential | One-sided canonical efficacy boundaries and supported futility rules through gsDesign or rpact, with integer enrollment planning for the supported normal design. |
| Adaptive sizing | Two-stage inverse-normal combination testing with conditional-power resizing and balanced integer enrollment for independent normal stages. |
| Survival | Schoenfeld proportional-hazards planning and exponential simulation, plus piecewise-exponential nonproportional-hazards simulation with a logrank decision. |
| Operating characteristics | Seeded Monte Carlo estimates with uncertainty and reproducible scenario comparisons. Fisher's exact test is available for binary simulation. |

For a reproducible R workflow, create, execute, and save a project.

```r
library(OpenTrialDesign)

design <- trial_project(
  "fixed_sample_size",
  list(endpoint = "normal", effect = 0.5, sd = 1, alpha = 0.05,
       power = 0.80, alternative = "two.sided"),
  title = "Synthetic two-arm superiority trial"
)
result <- execute_project(design)
result$data$n_per_arm

write_project(design, "design.json")
export_bundle(result, "design.zip", include_report = FALSE)
```

Project JSON records resolved inputs and the originating software version.
Export bundles include results, methodology, provenance, and file integrity
checks. [Method specifications](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/docs/METHOD-EXTENSIONS.md) · [Batch execution](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/deployment/README.md#run-a-saved-design-from-the-command-line)

## Advanced analyses

Choose **Advanced analyses**, set a method, then select **Run analysis**.
The result remains available in **Projects and exports** and **Scientific
reporting** until the next calculation. Review the saved assumptions when
the application flags later edits.

| Project workflow | Scope |
| --- | --- |
| `dunnett_design` | One-sided normal comparisons with known common SD and equally sized arms. Power is per comparison with a shared control. |
| `crossover_be` | Exact log-scale TOST power from PowerTOST for balanced AB/BA sequences with complete pairs. |
| `bayesian_binary` | Posterior probability of a higher response rate given aggregate counts and independent beta priors with integer shapes. |
| `recruitment_simulation` | Predictive time and direct costs with Poisson screening, uncertain rates and independent eligibility. |

```r
library(OpenTrialDesign)
project <- trial_project("dunnett_design", list(treatments = 3), "Shared control")
analysis <- execute_project(project)
analysis$data$n_total  # 328, including the control
render_report(analysis, "study.docx", "docx", language = "pt-BR")
```

Word and HTML reports require rmarkdown and Pandoc. PDF also needs LaTeX.
Select **PT-BR** or **ES** to change navigation, forms, planner and advanced
results, and report summaries. Some specialist messages and the technical
appendix remain in English. Language selection preserves project keys and data.

## Study planner

In **Study planner**, select a method and review its assumptions. Choose
**Calculate plan** to save a snapshot in the session. Costs use illustrative
values in the selected currency without exchange-rate conversion. Site and
cluster counts refer to different units. The dashboard lets you switch between
checks on the current fixed design and the latest planner snapshot.

```r
library(OpenTrialDesign)
p <- trial_project("cluster_design", list(
  cluster_size = 20, icc = .05, include_operations = TRUE,
  sites = 8, screen_rate = 2, screen_failure = .20, currency = "BRL"
))
result <- execute_project(p)
result_table(result)
export_script(result, "cluster-plan.R")
```

The [user guide](vignettes/user-guide.Rmd) describes assumptions for
`ancova_design()`, `binary_ni_design()`, `cluster_design()` and
`recruitment_plan()`. These development methods require independent
protocol-specific verification.

## Fixed-design tools in the development build

In **Sample size and power**, choose **Binary response**. The default
calculation uses the score approximation. Compare tests at the configured
evaluable enrollment or run the separate Fisher search. In **Projects and
exports**, select the desired result to download its R replay script.

```r
s <- trial_spec("binary", p_control = .30, effect = .15)
binary_calibration(s, 163)
plan <- trial_project("fixed_fisher", list(p_control = .30, effect = .15, loss = .15))
x <- execute_project(plan)
export_script(x, "replay.R")
mc_replications(half_width = .005, probability = .80)
```

## Scientific evidence and limitations

The stabilization campaign reran the original numerical matrix. Of 77
prespecified checks, **73 passed**, **two retained binary-calibration
failures**, and **two were not executed** because their required models are
outside the implemented scope. All **34 scientific examples** (30 catalog
examples and four extension fixtures) executed. The full installed R and
browser regression suites passed, Docker startup was verified, and all 14
modules were preserved. The campaign corrected incompatible adaptive
enrollment counts and separated working and imported project result contexts.

The existing uncorrected binary score test uses an asymptotic reference
distribution. Its discrete finite-sample rejection probability can exceed the
nominal significance level. In one retained calibration case, exact
enumeration gives about **5.69%** rejection at nominal **5%** with 50
participants per arm and a common event probability of 0.5. Default binary planning uses an approximation. In this development build,
`binary_calibration()` enumerates both tests for a specified enrollment and
`fisher_sample_size()` searches for the first equal-arm size attaining target
power under Fisher's exact test. The historical audit covers the stated release.

Adaptive sizing assumes independent normal stages. Sequential and survival
calculations require protocol-specific checks of enrollment, event timing,
and stopping rules. Clinical margin justification, full estimands,
intercurrent events, longitudinal endpoints, and multiple claims are outside
the implemented scope. OpenTrialDesign is intended for exploratory
pharmaceutical planning. Before using a result to set protocol enrollment or
support confirmatory inference, independently verify it against the protocol.
The evidence covers the tested models and confers no regulatory approval,
clinical qualification, or scientific certification.

- [Original scientific review](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/audit/scientific-review/01_EXECUTIVE_SUMMARY.md) and [evidence index](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/audit/PUBLICATION.md)
- [Numerical revalidation matrix](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/audit/scientific-remediation/05_NUMERICAL_REVALIDATION_MATRIX.csv) and [binary calibration study](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/audit/scientific-remediation/06_BINARY_CALIBRATION_STUDY.md)
- [Regression results](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/audit/scientific-remediation/09_REGRESSION_TEST_RESULTS.md) and [remaining limitations](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.1/audit/scientific-remediation/10_RESIDUAL_SCIENTIFIC_LIMITATIONS.md)
- [Changes by release](NEWS.md), [citation](CITATION.cff), and [license](LICENSE)
