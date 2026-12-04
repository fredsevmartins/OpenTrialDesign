## OpenTrialDesign 0.5.0

This release modernizes the R Shiny interface across all 14 modules. It adds
responsive sidebar navigation, scientific assumptions and technical details
panels, engine-backed planning views, and explicit status for frozen results.
It also corrects balanced integer adaptive enrollment and working versus
imported project integrity, including replay and export.

### Scientific evidence

- The original numerical suite recorded **73 passes**, **two retained binary
  calibration failures**, and **two checks outside the implemented model scope**.
- All **34 scientific examples** executed. The full installed R and browser
  regression suites passed, and local Docker build and Shiny startup were verified.
- The uncorrected binary score test can exceed nominal alpha in finite samples.
  Exact enumeration gives about 5.69% rejection at nominal 5% for 50 participants
  per arm at common event probability 0.5. Binary sizing remains approximate.
- OpenTrialDesign supports exploratory pharmaceutical planning. The tested
  scope establishes no regulatory approval, clinical qualification, or scientific
  certification.

[README and Docker instructions](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.0/README.md) ·
[Scientific evidence and limitations](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.0/audit/PUBLICATION.md)
