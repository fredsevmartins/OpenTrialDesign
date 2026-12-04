# Adaptive enrollment validation

The native sizing rule computes the squared standardized conditional-power requirement and applies stage-specific bounds. The corrected callback uses the same stage-specific conditional critical value and interim effect estimate, then chooses a complete two-subject block before the second-stage statistic is generated. The same prespecified combination weights apply. The corrected and legacy runs share each reported seed.

| Default fixture, 25,000 per scenario | Legacy revision | Balanced integer revision |
|---|---:|---:|
| Null rejection | 2.384% | 2.384% |
| Alternative rejection | 93.632% | 93.720% |
| Expected total under null | 308.393 | 308.467 |
| Expected total under alternative | 164.722 | 164.998 |
| Maximum observed total | 320 | 320 |
| Terminal totals incompatible with equal integer allocation, both scenarios | 8,712 | 0 |

Stage one is 80. For the default rule, 24,968 null and 19,148 alternative simulations continued. Mean additional enrollment among those continuing was 228.760 and 110.976, respectively. The fractions of all replications with changed stage-two enrollment were 99.808% and 76.180%. Exact binomial rejection and adaptation intervals, mean enrollment uncertainty and capped-design comparisons are in the output CSV. [Comparison](validation/adaptive-comparison.csv)

Independent integration uses Gaussian stage increments and a piecewise-constant stage-two allocation over the interim statistic. It compared rejection, expected total, continuation and adaptation for the default, fixed-stage and short-cap designs, with both null and alternative scenarios. All 24 checks met their stated Monte Carlo tolerances. The corrected default null’s exact interval was 2.198% to 2.581%. This supports the stated model and fixtures. Unequal stage variance, delayed outcomes and real monitoring remain outside this validation. [Independent code](validation/adaptive-revalidation.R) · [Reference results](validation/adaptive-reference.csv)
