# Scientific evidence for OpenTrialDesign 0.5.0

The [original scientific review](scientific-review/01_EXECUTIVE_SUMMARY.md)
documents the baseline findings. The
[remediation verdict](scientific-remediation/11_FINAL_SCIENTIFIC_VERDICT.md),
[revalidation matrix](scientific-remediation/05_NUMERICAL_REVALIDATION_MATRIX.csv),
and [regression results](scientific-remediation/09_REGRESSION_TEST_RESULTS.md)
document the later campaign.

The original audit and remediation evidence were retained intact locally. Three
original browser failure logs contained temporary workspace paths. Their public
copies replace those paths with `<test-workspace>` and preserve the exit details
and failure messages.

- [Original smoke test run](public-evidence/repository-browser-smoke.log)
- [Original methods browser run](public-evidence/repository-method-browser.log)
- [Original improvements browser run](public-evidence/repository-improvements-browser.log)

The original [review checksums](scientific-review/validation/SHA256SUMS) and
[remediation checksums](scientific-remediation/validation/SHA256SUMS) are
unchanged. In each audit directory, use
`sha256sum --ignore-missing -c validation/SHA256SUMS` to verify the available
originals. The three public log copies have different hashes because of the
path substitutions.
