# References

Status and publicly documented capabilities checked 4 December 2026. Package versions used for numerical work are recorded separately in [regression.log](validation/regression.log).

## Regulatory sources

| ID | Source and status |
|---|---|
| G01 | [FDA implementation of ICH E9](https://www.fda.gov/regulatory-information/search-fda-guidance-documents/e9-statistical-principles-clinical-trials), final, September 1998 |
| G02 | [FDA implementation of ICH E9(R1)](https://www.fda.gov/regulatory-information/search-fda-guidance-documents/e9r1-statistical-principles-clinical-trials-addendum-estimands-and-sensitivity-analysis-clinical), final, May 2021 |
| G03 | [FDA implementation of ICH E8(R1)](https://www.fda.gov/regulatory-information/search-fda-guidance-documents/e8r1-general-considerations-clinical-studies), final, April 2022 |
| G04 | [FDA Adaptive Design Clinical Trials for Drugs and Biologics](https://www.fda.gov/regulatory-information/search-fda-guidance-documents/adaptive-design-clinical-trials-drugs-and-biologics-guidance-industry), final, December 2019 |
| G05 | [FDA Non-Inferiority Clinical Trials to Establish Effectiveness](https://www.fda.gov/media/78504/download), final guidance, November 2016 |
| G06 | [FDA Multiple Endpoints in Clinical Trials](https://www.fda.gov/regulatory-information/search-fda-guidance-documents/multiple-endpoints-clinical-trials), final, October 2022 |
| G07 | [EMA reflection paper on confirmatory adaptive designs](https://www.ema.europa.eu/en/scientific-guidelines/methodological-issues-confirmatory-clinical-trials-planned-adaptive-design), adopted reflection paper, 2007 |
| G08 | [EMA multiplicity guideline page](https://www.ema.europa.eu/en/scientific-guidelines/multiplicity-issues-clinical-trials), current effective Points to Consider and a separately listed draft revision |
| G09 | [EMA non-inferiority and equivalence guideline page](https://www.ema.europa.eu/en/scientific-guidelines/non-inferiority-equivalence-comparisons-clinical-trials-0), draft revision, consultation closed May 2026. Existing references remain listed in the [EMA biostatistics index](https://www.ema.europa.eu/en/human-regulatory-overview/research-development/scientific-guidelines/clinical-efficacy-safety-guidelines/biostatistics-guidelines). |
| G10 | [EMA ICH E20 adaptive design page](https://www.ema.europa.eu/en/scientific-guidelines/ich-e20-adaptive-designs-clinical-trials), Step 2b draft, consultation closed |
| G11 | [FDA Interacting on Complex Innovative Trial Designs](https://www.fda.gov/regulatory-information/search-fda-guidance-documents/interacting-fda-complex-innovative-trial-designs-drugs-and-biological-products), final, December 2020 |

## Statistical and implementation sources

- [R stats documentation for two-sample t power](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/power.t.test.html) and [two-proportion power](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/power.prop.test.html). These document the wrapped calculations. The audit implements the quantiles, both tails and integer inversion separately.
- [R stats proportion test](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/prop.test.html) and [Fisher exact test](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/fisher.test.html). Exact binomial enumeration in the audit uses the joint mass of independent arm counts.
- [Schoenfeld, Sample-size formula for the proportional-hazards regression model](https://doi.org/10.2307/2531021), 1983. The audit integrates the event fraction over uniform entry.
- [Bauer and Köhne, Evaluation of experiments with adaptive interim analyses](https://doi.org/10.2307/2533441), 1994. Combination-test foundations.
- [Lehmacher and Wassmer, Adaptive sample size calculations in group sequential trials](https://doi.org/10.1111/j.0006-341X.1999.01286.x), 1999. Inverse-normal adaptation.
- [Royston and Parmar, Restricted mean survival time under nonproportional hazards](https://doi.org/10.1186/1471-2288-13-152), 2013. Alternative estimand for future study designs.
- [Morris, White and Crowther, Using simulation studies to evaluate statistical methods](https://doi.org/10.1002/sim.8086), 2019. ADEMP structure and simulation precision.
- [Pinheiro et al., Model-based dose finding under model uncertainty](https://doi.org/10.1002/sim.6052), 2014. MCP-Mod design and inference.
- [rpact reference](https://docs.rpact.org/reference/rpact.html), [gsDesign documentation](https://keaven.github.io/gsDesign/), [PowerTOST manual](https://cran.r-project.org/package=PowerTOST), [simsurv source and documentation](https://github.com/sambrilleman/simsurv), and [survival package](https://cran.r-project.org/package=survival). These locate adapter assumptions. Native-to-native comparisons are treated as wrapper evidence.

## Comparator sources

- [Cytel East Horizon design modules](https://cytel.com/east-horizon/) and [East module data sheet](https://cytel.com/wp-content/uploads/2024/05/Cytel-Data-Sheet-East-Horizon-Platform.pdf).
- [nQuery workflows](https://www.statsols.com/nquery/how-to-use-nquery) and [nQuery procedure listing](https://www.statsols.com/nquery/pricing). No pricing was assessed.
- [PASS procedure inventory](https://www.ncss.com/software/pass/procedures/).
- [SAS/STAT procedures](https://support.sas.com/documentation/onlinedoc/stat/indexproc.html).
- [ICON ADDPLAN neo announcement](https://investor.iconplc.com/news-releases/news-release-details/icon-announces-release-addplanr-neo). Historical vendor evidence.
- [DoseFinding](https://cran.r-project.org/package=DoseFinding), [RBesT](https://cran.r-project.org/package=RBesT), [gsDesign2](https://cran.r-project.org/package=gsDesign2), and [simtrial](https://cran.r-project.org/package=simtrial). Candidate building blocks and external comparators.
