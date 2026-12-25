## OpenTrialDesign 0.5.2

This version adds a study planner, four advanced analyses, a searchable
multilingual library and Word reporting. It includes ANCOVA, binary
noninferiority, equal-sized clusters, Fisher planning, binary calibration,
loss adjustment and Monte Carlo precision planning.

- Compare equally sized normal arms against one shared control with a
  one-sided Dunnett adjustment and known variance. Power is per comparison.
- Plan balanced two-period AB/BA bioequivalence with PowerTOST.
- Estimate posterior superiority from aggregate binary responses.
- Simulate recruitment time and direct cost under uncertain screening rates.
- Save frozen project JSON, CSV, replay scripts and HTML, Word or PDF reports.

Existing projects should use full categorical values. Archived non-PH
projects retain their seeds. Newly generated non-PH grids reserve two seeds
per row by default. The uncorrected binary score test can exceed nominal
alpha even with adequate cell counts. Check calibration at the planned
enrollment. Verify methods independently before using a design in a protocol.

[Installation](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.2/deployment/README.md)
· [Verification](https://github.com/fredsevmartins/OpenTrialDesign/blob/v0.5.2/docs/VERIFICATION-0.5.2.md)
