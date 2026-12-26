library(shiny)
library(OpenTrialDesign)
sys.source(system.file("shiny/advanced.R", package = "OpenTrialDesign"), envir = environment())
sys.source(system.file("shiny/diagnostics.R", package = "OpenTrialDesign"), envir = environment())
sys.source(system.file("shiny/planner.R", package = "OpenTrialDesign"), envir = environment())

decorative_icon <- function(...) {
  glyph <- shiny::icon(...)
  glyph$attribs[["aria-label"]] <- NULL
  glyph$attribs[["aria-hidden"]] <- "true"
  glyph
}

native_select <- function(...) selectInput(..., selectize = FALSE)

workspace_link <- function(page, label, ..., glyph = NULL, class = NULL) {
  tags$button(type = "button", class = paste(c("btn otd-link", class), collapse = " "), `data-workspace` = page,
    if (!is.null(glyph)) decorative_icon(glyph), label, ...)
}

metric_card <- function(label, output, page, glyph, palette) {
  workspace_link(page, NULL,
    span(class = paste("otd-metric-icon", palette), decorative_icon(glyph)),
    span(class = "otd-metric-copy", span(class = "otd-metric-label", label),
      uiOutput(output, inline = TRUE)),
    decorative_icon("chevron-right", class = "otd-chevron"), class = "otd-metric")
}

quick_action <- function(page, title, description, glyph) {
  workspace_link(page, NULL,
    decorative_icon(glyph, class = "otd-action-icon"),
    span(strong(title), span(class = "otd-muted", description)),
    decorative_icon("chevron-right", class = "otd-chevron"))
}

card_header <- function(title, description, glyph, action = NULL) {
  div(class = "otd-card-header", decorative_icon(glyph, class = "otd-section-icon"),
    div(h2(title), p(description)), action)
}

power_figure <- function(id) {
  tagList(
    div(class = "otd-power-plot", plotOutput(id, height = "100%")),
    div(class = "otd-chart-key",
      span(span(class = "otd-key-line"), "Analytical power"),
      span(span(class = "otd-key-target"), "Target power"),
      span(span(class = "otd-key-point"), "Minimum enrollment")))
}

dashboard <- tabPanel("Dashboard",
  div(class = "otd-page-heading otd-workspace-heading",
    span(class = "otd-heading-icon", decorative_icon("chart-simple")),
    div(h1("Dashboard"), p("Review the current study design, analytical planning and simulation activity."))),
  div(class = "otd-metrics",
    metric_card("Participants per arm", "dashboard_arm", "Sample size and power", "users", "blue"),
    metric_card("Total sample size", "dashboard_sample", "Sample size and power", "user-group", "teal"),
    metric_card("Target power", "dashboard_target", "Design configuration", "bullseye", "violet"),
    metric_card("Achieved power", "dashboard_achieved", "Sample size and power", "chart-simple", "green")),
  div(class = "otd-dashboard-row otd-dashboard-main",
    tags$section(class = "otd-card",
      card_header("Study design summary", "Live fixed-design assumptions", "clipboard-check"),
      uiOutput("dashboard_overview"),
      div(class = "otd-dashboard-actions",
        workspace_link("Design configuration", "Modify design", glyph = "pen-to-square"),
        tags$button(type = "button", class = "btn otd-link", `data-review` = "",
          decorative_icon("clipboard-check"), "Review assumptions"))),
    tags$section(class = "otd-card",
      card_header("Power curve", "Analytical power by total enrollment under the live assumptions", "chart-simple"),
      power_figure("dashboard_power"))),
  div(class = "otd-dashboard-row otd-dashboard-main",
    tags$section(class = "otd-card",
      card_header("Scientific review", "Choose the scope of these checks", "clipboard-check"),
      native_select("check_scope", "Design to check", c("Live fixed design" = "live", "Last study plan" = "planner")),
      workspace_link("Study planner", "Open study planner", glyph = "calendar-days")),
    uiOutput("design_checks")),
  div(class = "otd-dashboard-row otd-dashboard-bottom",
    tags$section(class = "otd-card",
      card_header("Session projects", "Opened projects and calculated results", "folder",
        workspace_link("Projects and exports", "View projects", decorative_icon("chevron-right"))),
      uiOutput("dashboard_projects")),
    tags$section(class = "otd-card",
      card_header("Workspace activity", "Current project, design and simulation", "bolt"),
      div(class = "otd-dashboard-context",
        div(span(class = "otd-metric-label", "Project"), uiOutput("dashboard_project")),
        div(span(class = "otd-metric-label", "Design"), uiOutput("dashboard_design")),
        div(span(class = "otd-metric-label", "Simulation"), uiOutput("dashboard_simulation"))),
      div(class = "otd-actions",
        quick_action("Sample size and power", "Calculate design", "Review fixed planning", "chart-simple"),
        quick_action("Monte Carlo simulation", "Run simulation", "Estimate power or type I error", "circle-play"),
        quick_action("Scientific reporting", "Generate report", "Document a calculated result", "file-lines")))))

empty_result <- function(title, description) {
  div(class = "otd-empty otd-result-empty", decorative_icon("chart-simple"),
    div(strong(title), p(description)))
}

technical_details <- function(..., label = "Technical details") {
  tags$details(class = "otd-disclosure otd-technical",
    tags$summary(decorative_icon("clipboard-check"), label),
    div(class = "otd-technical-body", ...))
}

parameter_group <- function(title, ..., description = NULL) {
  tags$fieldset(class = "otd-parameter-card",
    tags$legend(title), if (!is.null(description)) p(class = "otd-field-help", description),
    div(class = "otd-fields", ...))
}

fixed_controls <- div(id = "fixed-controls",
  parameter_group("Endpoint and hypothesis",
    native_select("endpoint", "Endpoint", c("Normal mean" = "normal", "Binary response" = "binary")),
    native_select("alternative", "Alternative hypothesis", c("Two-sided" = "two.sided", "Treatment greater" = "greater", "Treatment less" = "less"))),
  parameter_group("Treatment effect and variability",
    numericInput("effect", "Treatment minus control effect", 0.5, step = 0.05),
    conditionalPanel("input.endpoint === 'normal'", numericInput("sd", "Common standard deviation", 1, min = 0.01)),
    conditionalPanel("input.endpoint === 'binary'", numericInput("pcontrol", "Control response probability", 0.3, min = 0.001, max = 0.999))),
  parameter_group("Statistical significance and target power",
    numericInput("alpha", "Total fixed-design alpha", 0.05, min = 0.001, max = 0.2),
    numericInput("power", "Target power", 0.8, min = 0.5, max = 0.99)),
  parameter_group("Enrollment configuration",
    numericInput("n", "Participants per arm for power evaluation", 64, min = 2),
    numericInput("loss_pct", "Expected losses per arm (%) for sizing", 0, min = 0, max = 99, step = 1),
    description = "The fixed design uses two equally sized arms. This enrollment also applies to fixed-design simulations."),
  actionButton("calculate", "Calculate design", icon = decorative_icon("calculator"), class = "btn-primary"))

settings_panel <- tags$details(id = "shared-settings", class = "otd-card otd-disclosure",
  tags$summary(decorative_icon("sliders"), "Study and simulation settings"),
  div(class = "otd-settings",
    div(id = "fixed-controls-home", fixed_controls),
    div(id = "simulation-controls-home",
      tags$fieldset(id = "simulation-controls", class = "otd-parameter-card",
        tags$legend("Simulation settings"),
      div(class = "otd-fields",
        numericInput("nsim", "Replications (maximum 100,000 in app)", 1000, min = 2, max = 100000),
        numericInput("seed", "Random seed", 2026, min = 0)),
      helpText("Jobs run in a separate R process. You can switch sections, inspect saved results or cancel a running job.")))))

sample_size_page <- tabPanel("Sample size and power",
  div(class = "otd-page-heading otd-workspace-heading",
    span(class = "otd-heading-icon", decorative_icon("chart-simple")),
    div(h1("Sample size and power"),
      p("Plan a fixed, two-arm superiority trial with equal allocation."))),
  div(class = "otd-sample-workspace",
    tags$section(class = "otd-study-inputs", `aria-labelledby` = "sample-input-title",
      h2(id = "sample-input-title", "Study parameters"),
      p(class = "otd-workspace-note", "Live inputs"),
      div(id = "sample-input-slot"),
      conditionalPanel("input.endpoint === 'binary'",
        parameter_group("Exact binary methods",
          actionButton("calibrate", "Compare tests at configured enrollment"),
          numericInput("fisher_limit", "Fisher search limit per arm", 300, min = 2, max = 1000),
          actionButton("plan_fisher", "Plan with Fisher’s exact test"),
          description = "Use the evaluation size above for calibration. The Fisher search starts at two per arm.")),
      div(id = "sample-review-slot")),
    tags$section(class = "otd-study-results", `aria-labelledby` = "sample-results-title",
      h2(id = "sample-results-title", "Scientific results"),
      conditionalPanel("input.endpoint === 'binary'",
        uiOutput("exact_results")),
      uiOutput("fixed_result_summary"),
      conditionalPanel("output.has_fixed_plan",
        tags$section(class = "otd-card otd-sample-figure",
          card_header("Power curve", "Calculated power across total enrollment", "chart-simple"),
          power_figure("fixed_power_curve"))),
      technical_details(
        uiOutput("fixed_method"),
        div(class = "otd-table-wrap", tableOutput("fixed_table")),
        tags$h3("Raw R output"), verbatimTextOutput("fixed")))))

nav_groups <- list(
  "Overview" = c("Dashboard" = "house"),
  "Study design" = c("Study planner" = "calendar-days", "Design configuration" = "gear", "Sample size and power" = "chart-simple",
    "Group sequential designs" = "layer-group", "Adaptive designs" = "diagram-project"),
  "Advanced methods" = c("Advanced analyses" = "microscope", "Survival studies" = "heart-pulse", "Non-PH survival" = "hourglass-half",
    "Margins and allocation" = "scale-balanced"),
  "Simulation & analysis" = c("Monte Carlo simulation" = "play", "Scenario comparison" = "chart-column"),
  "Project management" = c("Projects and exports" = "folder", "Scientific reporting" = "file-lines"),
  "Resources" = c("Example library" = "book-open", "User guide" = "circle-question"))

report_source_home <- div(id = "report-source-home",
  div(id = "report-source-control",
    native_select("report_source", "Calculated result", c("Fixed sample size"="fixed", "Study planner"="planner", "Advanced analyses"="advanced", "Fixed power"="power", "Binary calibration"="calibration", "Fisher sample size"="fisher", "Sequential boundaries"="seq", "Sequential enrollment"="seqsample", "Adaptive simulation"="adaptive", "Survival planning"="survival", "Fixed simulation"="sim", "Survival simulation"="survsim", "Imported project"="imported", "Example"="example", "Normal margin design"="means", "Margin simulation"="means_mc", "Non-PH survival simulation"="nonph"))))

analysis_page <- function(page, description, glyph, controls, results,
                          control_title = "Configuration", result_title = "Results") {
  tabPanel(page,
    div(class = "otd-page-heading otd-workspace-heading",
      span(class = "otd-heading-icon", decorative_icon(glyph)),
      div(h1(page), p(description))),
    div(class = "otd-analysis-workspace",
      tags$section(class = "otd-study-inputs", `aria-label` = control_title,
        h2(control_title), controls),
      tags$section(class = "otd-study-results", `aria-label` = result_title,
        h2(result_title), results)))
}

result_card <- function(title, description, glyph, ...) {
  tags$section(class = "otd-card otd-result-card",
    card_header(title, description, glyph), ...)
}

actions <- function(...) div(class = "otd-analysis-actions", ...)

workspace <- tabsetPanel(id = "workspace", type = "pills", selected = "Dashboard",
  dashboard, planner_ui(), advanced_ui(),
  analysis_page("Design configuration", "Set the live assumptions for a fixed, two-arm superiority trial.", "gear",
    tagList(div(id = "design-input-slot"),
      p(class = "otd-field-help", "Calculating a design creates a snapshot. Later changes apply to future analyses.")),
    tagList(
      result_card("Current study design", "Live specification", "clipboard-check", uiOutput("design_summary")),
      div(id = "design-review-slot"),
      technical_details(verbatimTextOutput("specification"))),
    "Study parameters", "Design overview"),
  sample_size_page,
  analysis_page("Group sequential designs", "Plan one-sided efficacy analyses and engine-specific stopping boundaries.", "layer-group",
    tagList(
      parameter_group("Analysis timing",
        textInput("information", "Cumulative information fractions (comma-separated)", "0.5,1")),
      parameter_group("Boundary engine and alpha spending",
        native_select("engine", "Boundary engine", c("gsDesign", "rpact")),
        native_select("spending", "Alpha spending", c("O’Brien–Fleming" = "OF", "Pocock" = "Pocock")),
        numericInput("gsalpha", "One-sided efficacy alpha", .025, min = .001, max = .2)),
      parameter_group("Stopping and enrollment",
        native_select("futility", "Futility rule", c("none", "binding", "nonbinding")),
        description = "Upper efficacy boundaries are one-sided. Integer enrollment uses the shared positive normal mean effect and common SD. rpact recalibrates the design at the realized information fractions."),
      actions(actionButton("sequential", "Calculate boundaries", class = "btn-primary"),
        actionButton("seqsample", "Plan integer enrollment with rpact"))),
    tagList(uiOutput("sequential_summary"),
      conditionalPanel("output.has_sequential_plot",
        result_card("Stopping boundaries", "Efficacy and any configured futility rule", "chart-line", plotOutput("sequential_plot", height = "275px"))),
      conditionalPanel("output.has_spending",
        result_card("Cumulative alpha spending", "Native engine spending at each analysis", "chart-simple", plotOutput("sequential_spending_plot", height = "225px"))),
      conditionalPanel("output.has_seqsample",
        result_card("Integer stage enrollment", "Native rpact stage plan at the realized information fractions", "users",
          div(class = "otd-table-wrap", tableOutput("seqsample_table")))),
      technical_details(verbatimTextOutput("sequential_result"), verbatimTextOutput("seqsample_result"))),
    "Interim analysis configuration"),
  analysis_page("Adaptive designs", "Plan an inverse-normal combination design with conditional-power resizing.", "diagram-project",
    tagList(
      div(class = "otd-note", p("The engine evaluates equality-null and alternative scenarios for one-sided positive normal-mean superiority with common SD and prespecified combination weights. The fixed-design alternative selector does not change this procedure.")),
      parameter_group("Stage configuration",
        numericInput("stage1", "First-stage total enrollment", 80, min = 4, step = 2),
        numericInput("planned", "Initially planned total enrollment", 160, min = 8, step = 2)),
      parameter_group("Adaptation rule",
        numericInput("min2", "Minimum additional stage-two enrollment", 40, min = 4, step = 2),
        numericInput("max2", "Maximum additional stage-two enrollment", 240, min = 4, step = 2),
        numericInput("targetcp", "Target conditional power", .8, min = .01, max = .99),
        description = "Effect, common SD, one-sided alpha, replications and seed come from the shared study settings and sequential alpha control."),
      actions(actionButton("adaptive", "Start adaptive simulation", class = "btn-primary"))),
    tagList(uiOutput("adaptive_summary"),
      conditionalPanel("output.has_adaptive",
        result_card("Rejection probabilities", "Exact binomial 95% Monte Carlo intervals", "chart-simple", plotOutput("adaptive_plot", height = "240px"))),
      technical_details(verbatimTextOutput("adaptive_result"))),
    "Adaptive design configuration"),
  analysis_page("Survival studies", "Plan events and enrollment under proportional exponential hazards.", "heart-pulse",
    tagList(
      parameter_group("Survival assumptions",
        numericInput("hr", "Treatment/control hazard ratio", .7, min = .01, max = .99),
        numericInput("median", "Control median survival", 12, min = .01)),
      parameter_group("Accrual and follow-up",
        numericInput("accrual", "Uniform accrual duration", 18, min = .01),
        numericInput("followup", "Additional follow-up after accrual", 12, min = .01),
        description = "Use one time unit for all durations, such as months."),
      parameter_group("Independent dropout",
        numericInput("dropout", "Dropout probability", 0, min = 0, max = .99),
        numericInput("dropouttime", "Duration defining dropout probability", 12, min = .01)),
      parameter_group("Simulation stopping",
        numericInput("events", "Event target (0 = administrative cutoff only)", 0, min = 0, step = 1),
        checkboxInput("survnull", "Simulate equality null (HR = 1)", FALSE),
        description = "Simulation stops at the event target or the administrative cap, whichever comes first. Enrollment, replications and seed are shared settings."),
      actions(actionButton("survival", "Plan survival study", class = "btn-primary"),
        actionButton("survsim", "Start survival simulation"))),
    tagList(uiOutput("survival_summary"),
      conditionalPanel("output.has_survival_plan",
        result_card("Survival by follow-up time", "Model-implied survival under the frozen planning assumptions", "heart-pulse", plotOutput("survival_profiles", height = "255px"))),
      technical_details(verbatimTextOutput("survival_result"), verbatimTextOutput("survsim_result"))),
    "Survival configuration"),
  analysis_page("Non-PH survival", "Evaluate a prespecified piecewise exponential survival profile.", "hourglass-half",
    tagList(
      parameter_group("Interval definitions",
        textInput("nph_times", "Interval start times (first must be zero)", "0,6"),
        textInput("nph_control", "Control hazard in each interval", "0.06,0.06"),
        textInput("nph_treatment", "Treatment hazard in each interval", "0.06,0.03"),
        description = "Comma-separated values correspond by position. The final interval is unbounded."),
      parameter_group("Enrollment and event analysis",
        numericInput("nph_n", "Maximum total enrollment (multiple of allocation block)", 200, min = 4),
        numericInput("nph_events", "Final event target", 100, min = 2),
        numericInput("nph_at", "Treatment subjects per allocation block", 1, min = 1, max = 20),
        numericInput("nph_ac", "Control subjects per allocation block", 1, min = 1, max = 20),
        numericInput("nph_alpha", "One-sided logrank alpha", .025, min = .001, max = .2)),
      parameter_group("Accrual and dropout",
        numericInput("nph_accrual", "Uniform accrual duration", 12, min = .01),
        numericInput("nph_dropout", "Independent dropout probability", 0, min = 0, max = .99),
        numericInput("nph_dropout_time", "Duration defining dropout probability", 12, min = .01),
        description = "Use one time unit for all durations. Event-driven simulations have no added administrative follow-up cap."),
      actions(actionButton("nph_simulate", "Simulate null and alternative profiles", class = "btn-primary"))),
    tagList(
      div(class = "otd-note", p("No single constant hazard ratio is estimated. A one-sided logrank test can have poor power under delayed or crossing effects. Rejection does not establish benefit at every time point. The engine aborts if any replication fails to reach the event target. Complete attainment is an execution requirement and cannot establish calendar feasibility.")),
      result_card("Configured intervals", "Live hazard inputs by follow-up interval", "table", uiOutput("nonph_intervals")),
      uiOutput("nonph_summary"),
      conditionalPanel("output.has_nonph",
        result_card("Survival profiles", "Model-implied curves for the frozen alternative hazard profiles", "heart-pulse", plotOutput("nonph_profiles", height = "255px"))),
      technical_details(verbatimTextOutput("nph_result"))),
    "Piecewise survival configuration"),
  analysis_page("Margins and allocation", "Plan or evaluate unequal-allocation normal superiority, noninferiority and equivalence.", "scale-balanced",
    tagList(
      parameter_group("Scientific objective",
        native_select("mean_hypothesis", "Scientific objective", c("Noninferiority" = "noninferiority", "Equivalence (TOST)" = "equivalence", "Superiority" = "superiority")),
        conditionalPanel("input.mean_hypothesis !== 'equivalence'", native_select("mean_direction", "Alternative direction", c("Greater" = "greater", "Less" = "less", "Two-sided (superiority only)" = "two.sided")))),
      parameter_group("Effect and clinical margin",
        numericInput("mean_effect", "Assumed treatment minus control mean", 0),
        numericInput("mean_sd", "Common SD", 1, min = .01),
        conditionalPanel("input.mean_hypothesis === 'noninferiority'", numericInput("mean_margin", "Positive allowable loss margin", .3, min = .001)),
        conditionalPanel("input.mean_hypothesis === 'equivalence'",
          numericInput("mean_lower", "Lower equivalence bound", -.3), numericInput("mean_upper", "Upper equivalence bound", .3),
          helpText("TOST requires both one-sided rejections. Alpha applies to each component. The global intersection-union level is alpha."))),
      parameter_group("Significance and allocation",
        numericInput("mean_alpha", "Alpha (one-sided NI/TOST; total for two-sided superiority)", .025, min = .001, max = .2),
        numericInput("mean_power", "Target power", .8, min = .5, max = .99),
        numericInput("mean_ratio", "Planned treatment/control ratio", 2, min = .1, max = 10)),
      parameter_group("Explicit enrollment",
        checkboxInput("mean_existing", "Evaluate power at explicit arm sizes instead of planning enrollment", FALSE),
        numericInput("mean_nc", "Explicit control enrollment", 100, min = 2),
        numericInput("mean_nt", "Explicit treatment enrollment", 200, min = 2),
        description = "Simulations always use these explicit sizes and the shared replications and seed. Noninferiority evaluates its loss-margin null. Equivalence evaluates both boundary nulls."),
      actions(actionButton("mean_calculate", "Calculate normal margin design", class = "btn-primary"),
        actionButton("mean_simulate", "Simulate margin boundaries and alternative"))),
    tagList(
      div(class = "otd-note", p("This workflow assumes independent normal groups with a common variance. Justify clinical margins before inspecting data.")),
      uiOutput("means_summary"),
      conditionalPanel("output.has_means_plan",
        result_card("Hypothesis and margin", "Assumed effect and prespecified boundary values", "bullseye", plotOutput("means_margin_plot", height = "180px"))),
      technical_details(verbatimTextOutput("mean_result"), verbatimTextOutput("mean_mc_result"))),
    "Normal-means configuration"),
  analysis_page("Monte Carlo simulation", "Estimate fixed-design power or type I error with reproducible Monte Carlo runs.", "play",
    tagList(
      result_card("Study design", "Live fixed-design assumptions", "clipboard-check",
        uiOutput("simulation_design"), workspace_link("Design configuration", "Edit design", glyph = "pen-to-square")),
      parameter_group("Scenario and analysis",
        checkboxInput("null", "Equality-null scenario", TRUE),
        conditionalPanel("input.endpoint === 'binary'",
          native_select("binary_test", "Binary analysis (explicit choice)", c("Asymptotic score" = "score", "Conditional Fisher exact" = "fisher")),
          helpText("For matched Fisher sizing, use the Fisher planner in Sample size and power."))),
      div(id = "simulation-controls-slot"),
      parameter_group("Monte Carlo precision",
        numericInput("mc_width", "Desired 95% half-width (percentage points)", 1, min = .01, max = 25, step = .1),
        uiOutput("mc_advice"), actionButton("apply_mc", "Use suggested replications"),
        description = "Normal approximation at 50% rejection, where variance is largest. The final exact interval can be wider."),
      actions(actionButton("simulate", "Start fixed trial simulation", class = "btn-primary"))),
    tagList(uiOutput("simulation_summary"),
      conditionalPanel("output.has_simulation_plot",
        result_card("Rejection probability", "Exact binomial 95% Monte Carlo interval", "chart-simple", plotOutput("simulation_plot", height = "245px"))),
      technical_details(verbatimTextOutput("simulation_result"))),
    "Simulation configuration", "Simulation results"),
  analysis_page("Scenario comparison", "Compare frozen designs over the existing effect and target-power grid.", "chart-column",
    tagList(
      parameter_group("Scenario grid",
        textInput("grid_effects", "Effects (comma-separated)", "0.3,0.5"),
        textInput("grid_powers", "Target powers (comma-separated)", "0.8,0.9")),
      parameter_group("Simulation options",
        checkboxInput("grid_simulate", "Simulate each scenario at the configured enrollment", FALSE),
        checkboxInput("grid_null", "Evaluate equality null in batch simulations", TRUE),
        description = "Maximum 36 scenarios and 100,000 total replications. Binary batches use the uncorrected score test. Standalone Fisher selection does not apply."),
      uiOutput("scenario_count"),
      actions(actionButton("compare", "Compare scenarios", class = "btn-primary"))),
    tagList(
      div(class = "otd-note", p("Each scenario preserves its exact assumptions. Monte Carlo intervals are marginal and provide no simultaneous coverage claim.")),
      uiOutput("comparison_empty"),
      conditionalPanel("output.has_scenario_power",
        result_card("Achieved power by scenario", "Dashed lines mark each panel’s target", "chart-simple", plotOutput("scenario_power_plot", height = "240px"))),
      conditionalPanel("output.has_scenario_heatmap",
        result_card("Sensitivity plot", "Required enrollment or simulated alternative rejection with marginal intervals", "chart-column", plotOutput("scenario_heatmap", height = "285px"))),
      conditionalPanel("output.has_comparison",
        result_card("Comparison table", "Engine, method and results for each scenario", "table",
          div(role = "region", `aria-label` = "Scrollable scenario results", tabindex = "0", class = "otd-table-wrap", tableOutput("comparison")),
          actions(downloadButton("comparison_csv", "Export scenario CSV"),
            downloadButton("comparison_bundle", "Download complete scenario bundle"))))),
    "Comparison configuration"),
  analysis_page("Projects and exports", "Open and replay a portable project or export a frozen result.", "folder",
    tagList(
      result_card("Open a saved project", "Replay a portable OpenTrialDesign JSON file", "folder-open",
        fileInput("project_file", "Open a project (.json)", accept = ".json"), uiOutput("project_execute")),
      result_card("Select result", "The selection also applies to scientific reporting", "file-lines",
        report_source_home, uiOutput("downloads"))),
    tagList(
      result_card("Project information", "Opened project and selected result metadata", "clipboard-check", uiOutput("project_metadata")),
      technical_details(tags$h3("Selected result snapshot"), verbatimTextOutput("snapshot"),
        tags$h3("Opened project"), verbatimTextOutput("import_preview"))),
    "Project controls", "Project record"),
  analysis_page("Scientific reporting", "Generate a methodological report from an existing frozen result.", "file-lines",
    tagList(
      result_card("Report configuration", "Choose a calculated result and an available format", "sliders",
        div(id = "report-source-slot"),
        native_select("report_format", "Report format", c("HTML" = "html", "Word (.docx)" = "docx", "PDF (requires LaTeX)" = "pdf")),
        uiOutput("report_download"), textOutput("report_help")),
      workspace_link("Projects and exports", "Open project exports", glyph = "folder")),
    tagList(
      result_card("Report contents", "The existing generator includes the following sections", "list",
        tags$ul(class = "otd-guide-list",
          tags$li("Design and numerical results"),
          tags$li("Statistical specification"),
          tags$li("Method, assumptions, validation status and software versions"),
          tags$li("Rendering environment and replay project"))),
      result_card("Selected analysis", "Scientific summary of the frozen result", "clipboard-check", uiOutput("report_summary"))),
    "Reporting controls", "Report overview"),
  analysis_page("Example library", "Search the version-1 catalog and execute a reproducible example.", "book-open",
    tagList(
      result_card("Find an example", "Search the catalog by identifier, title or assumptions", "magnifying-glass",
        textInput("example_search", "Search examples", placeholder = "Normal, survival, TD-001"),
        native_select("example", "Scientific example", sprintf("TD-%03d", 1:30)),
        actionButton("runexample", "Execute example", class = "btn-primary")),
      result_card("Selected example", "Documentation supplied with the catalog", "clipboard-check", uiOutput("catalog_selection"))),
    tagList(
      result_card("Catalog", "Version-1 workflows and assumptions", "table", uiOutput("catalog_table")),
      uiOutput("example_summary"),
      technical_details(tags$h3("Example assumptions"), verbatimTextOutput("example_assumptions"),
        tags$h3("Example output"), verbatimTextOutput("example_result"))),
    "Example controls", "Example library and results"),
  analysis_page("User guide", "Follow a study from scientific assumptions through reproducible reporting.", "circle-question",
    tagList(
      result_card("Workflow", "A practical order for designing and reviewing a study", "list",
        tags$ol(class = "otd-guide-list",
          tags$li("Define the endpoint, effect, direction, alpha and target power."),
          tags$li("Calculate enrollment and inspect achieved analytical power."),
          tags$li("Simulate under the named alternative and the appropriate null."),
          tags$li("Review Monte Carlo uncertainty and save the exact project."),
          tags$li("Export results, the reproducibility bundle or a methodological report.")),
        downloadButton("guide", "Download full user guide"))),
    tagList(
      result_card("Methods and interpretation", "Scientific boundaries for supported workflows", "book-open",
        tags$dl(class = "otd-guide-topics",
          tags$dt("Fixed and binary designs"), tags$dd("Fixed design assumes equal allocation. Default binary planning is asymptotic. Fisher sizing is available separately. Review sparse counts and select the simulation analysis explicitly."),
          tags$dt("Sequential and adaptive designs"), tags$dd("Sequential alpha is one-sided and binding futility must be followed. Adaptive resizing uses the prespecified inverse-normal procedure."),
          tags$dt("Survival and clinical margins"), tags$dd("Proportional-hazards planning assumes exponential survival and independent censoring. Non-PH logrank rejection does not establish benefit at every time. Justify clinical margins in advance."),
          tags$dt("Reproducibility and validation"), tags$dd("Freeze the specification, record the seed and software versions, and replay the saved project. A successful calculation does not establish independent scientific validation."))),
      result_card("Runtime capabilities", "Engines and report renderers available in this installation", "gear",
        div(class = "otd-table-wrap", tableOutput("capabilities")))),
    "Guide and documentation", "Scientific reference")
)

ui <- fluidPage(title = "OpenTrialDesign — Clinical trial design and simulation", lang = "en",
  tags$head(
    tags$link(rel = "stylesheet", href = "workspace.css"),
    tags$script(id = "i18n-catalog", type = "application/json",
      HTML(paste(readLines(catalog_path, encoding = "UTF-8"), collapse = "\n"))),
    tags$script(src = "workspace.js", defer = NA),
    tags$script(src = "language.js", defer = NA)),
  tags$a(href = "#main-content", class = "skip-link", "Skip to main content"),
  div(id = "otd-shell",
    tags$aside(id = "sidebar", `aria-label` = "Workspace navigation",
      div(class = "otd-brand",
        div(class = "otd-mark", `aria-hidden` = "true", span(), span(), span()),
        div(class = "otd-brand-name", strong("OpenTrialDesign"),
          shiny::tags$small("Clinical trial design & simulation")),
        tags$button(id = "sidebar-close", type = "button", class = "otd-icon-button",
          `aria-label` = "Close navigation", decorative_icon("xmark"))),
      tags$nav(id = "sidebar-nav", `aria-label` = "Modules"),
      div(id = "sidebar-labels", hidden = NA,
        lapply(names(nav_groups), function(group) {
          div(`data-group` = group, lapply(names(nav_groups[[group]]), function(page) {
            span(`data-page` = page, decorative_icon(nav_groups[[group]][[page]]))
          }))
        }))),
    div(id = "sidebar-backdrop", `aria-hidden` = "true"),
    div(id = "otd-workspace",
      tags$header(class = "otd-toolbar",
        tags$button(type = "button", id = "sidebar-toggle", class = "otd-icon-button",
          `aria-label` = "Toggle navigation", `aria-controls` = "sidebar", `aria-expanded` = "false",
          decorative_icon("bars")),
        workspace_link("Projects and exports", span(class = "otd-project-label", "Project"),
          textOutput("header_project", inline = TRUE), decorative_icon("chevron-right"), glyph = "folder"),
        div(class = "otd-toolbar-right",
          tags$select(id = "language", class = "shiny-input-select", `aria-label` = "Language / Idioma",
            tags$option(value = "en", "EN"), tags$option(value = "pt-BR", "PT-BR"), tags$option(value = "es", "ES")),
          div(class = "otd-status", role = "status", `aria-live` = "polite", `aria-atomic` = "true",
            uiOutput("job_status_icon", inline = TRUE), strong("Simulation"),
            textOutput("job_status", inline = TRUE)),
          div(class = "otd-cancel-slot",
            conditionalPanel("output.job_active", actionButton("cancel", NULL, icon = decorative_icon("stop"),
              class = "otd-icon-button otd-cancel", `aria-label` = "Cancel active simulation",
              title = "Cancel active simulation"))),
          tags$button(type = "button", id = "settings-toggle", class = "otd-icon-button",
            `aria-label` = "Study and simulation settings", title = "Study and simulation settings",
            `aria-controls` = "shared-settings", `aria-expanded` = "false", decorative_icon("sliders")),
          workspace_link("User guide", NULL, glyph = "circle-question",
            `aria-label` = "User guide", title = "User guide"))),
      tags$main(id = "main-content", tabindex = "-1",
        settings_panel,
        uiOutput("binary_guidance"),
        tags$details(id = "scientific-contract", class = "otd-card otd-disclosure",
          tags$summary(decorative_icon("clipboard-check"), "Review scientific assumptions"),
          uiOutput("scientific_review")),
        workspace))))

print_technical <- function(x) {
  withr::local_options(list(digits = 17))
  print(req(x))
}

number_label <- function(x) format(x, big.mark = ",", trim = TRUE, scientific = FALSE)
percent_label <- function(x) paste0(number_label(signif(100 * x, 4)), "%")

fixed_hypothesis <- function(alternative) {
  switch(alternative, two.sided = "two-sided", greater = "one-sided (treatment greater)",
    less = "one-sided (treatment less)")
}

fixed_inputs_changed <- function(parameters, enrollment, plan, evaluation) {
  fields <- c("endpoint", "effect", "alpha", "power", "alternative",
    if (plan$specification$endpoint == "normal") "sd" else "p_control")
  differs <- function(x, y) !isTRUE(all.equal(x, y, tolerance = 0))
  differs(parameters[fields], plan$specification[fields]) ||
    (!is.null(evaluation) && differs(enrollment, evaluation$data$n_per_arm))
}

fixed_kpi <- function(label, value, glyph, palette) {
  div(class = "otd-card otd-sample-kpi",
    span(class = paste("otd-metric-icon", palette), decorative_icon(glyph)),
    div(span(class = "otd-metric-label", label), strong(class = "otd-metric-value", value)))
}

scientific_table <- function(data, label, loc = identity) {
  headings <- loc(names(data))
  unchanged <- headings == names(data)
  headings[unchanged] <- tools::toTitleCase(gsub("_", " ", headings[unchanged], fixed = TRUE))
  div(class = "otd-table-wrap", role = "region", `aria-label` = loc(label), tabindex = "0",
    tags$table(class = "table",
      tags$thead(tags$tr(lapply(headings, function(column) tags$th(scope = "col", column)))),
      tags$tbody(lapply(seq_len(nrow(data)), function(i) {
        tags$tr(lapply(data, function(column) tags$td(as.character(column[[i]]))))
      }))))
}

fixed_power_plot <- function(plan, lang = "en") {
  spec <- plan$specification
  n <- plan$data$n_per_arm
  sizes <- unique(sort(c(n, round(seq(max(2, n * 0.3),
    min(.Machine$integer.max - 1, n * 1.65), length.out = 31)))))
  curve <- data.frame(total = 2 * sizes,
    power = vapply(sizes, function(size) trial_power(spec, size)$data$power, numeric(1)))
  mark <- data.frame(total = plan$data$n_total, power = plan$data$achieved_power)
  ggplot2::ggplot(curve, ggplot2::aes(x = .data$total, y = .data$power)) +
    ggplot2::geom_area(fill = "#DEF4F4") +
    ggplot2::geom_hline(yintercept = spec$power, colour = "#687B91", linetype = "dashed") +
    ggplot2::annotate("segment", x = mark$total, xend = mark$total, y = 0, yend = mark$power,
      colour = "#687B91", linetype = "dashed") +
    ggplot2::geom_line(colour = "#008C95", linewidth = 1) +
    ggplot2::geom_point(data = mark, colour = "#006D75", size = 3, stroke = 1) +
    ggplot2::scale_x_continuous(labels = number_label) +
    ggplot2::scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, .2),
      labels = percent_label, expand = ggplot2::expansion(mult = c(0, .03))) +
    ggplot2::labs(x = translated("Total sample size (N)", lang),
      y = translated("Power", lang)) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_line(colour = "#E8EDF3"),
      axis.title = ggplot2::element_text(colour = "#102A43"),
      axis.text = ggplot2::element_text(colour = "#465D73"),
      plot.margin = ggplot2::margin(8, 12, 4, 4))
}

fixed_power_alt <- function(plan, loc = identity) {
  paste(loc("Analytical power rises with enrollment. The minimum total sample size is"),
    number_label(plan$data$n_total), loc("with achieved power"),
    percent_label(plan$data$achieved_power), loc("against a target of"),
    percent_label(plan$specification$power))
}

analysis_theme <- function() {
  ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
      axis.text = ggplot2::element_text(colour = "#465D73"),
      axis.title = ggplot2::element_text(colour = "#102A43"),
      legend.position = "bottom")
}

summary_rows <- function(fields, label) {
  div(class = "otd-table-wrap",
    tags$table(class = "table otd-assumptions", `aria-label` = label,
      tags$tbody(lapply(names(fields), function(name) {
        tags$tr(tags$th(scope = "row", name), tags$td(fields[[name]]))
      }))))
}

fixed_design_summary <- function(spec, lang = "en") {
  fields <- c("Endpoint" = if (spec$endpoint == "normal") "Normal mean" else "Binary response",
    "Treatment minus control effect" = number_label(spec$effect),
    if (spec$endpoint == "normal") c("Common standard deviation" = number_label(spec$sd))
    else c("Control response probability" = number_label(spec$p_control)),
    "Hypothesis" = fixed_hypothesis(spec$alternative),
    "Design" = "Fixed, parallel-group superiority",
    "Allocation" = "1:1",
    "Total alpha" = number_label(spec$alpha),
    "Target power" = percent_label(spec$power))
  stats::setNames(translated(unname(fields), lang), names(fields))
}

snapshot_status <- function(stale, loc = identity) {
  div(class = "otd-result-state", role = "status",
    if (stale) span(class = "otd-state-pill is-stale", decorative_icon("clock"), loc("Outdated"))
    else span(class = "otd-state-pill is-ready", decorative_icon("check"), loc("Calculated")),
    if (stale) loc("Inputs have changed. Rerun the analysis to refresh this result.")
    else loc("Frozen analysis result."))
}

project_changed <- function(saved, live) {
  if (is.null(saved)) return(FALSE)
  live <- tryCatch(live, error = function(e) NULL)
  if (is.null(live) || !identical(saved$workflow, live$workflow)) return(TRUE)
  keys <- names(saved$parameters)
  if (startsWith(saved$workflow, "fixed_")) {
    keys <- setdiff(keys, if (saved$parameters$endpoint == "normal") "p_control" else "sd")
    if (saved$parameters$endpoint == "normal") keys <- setdiff(keys, "binary_test")
  }
  if (saved$workflow %in% c("means_design", "means_simulation")) {
    inactive <- switch(saved$parameters$hypothesis, superiority = c("margin", "lower", "upper"),
      noninferiority = c("lower", "upper"), equivalence = "margin")
    keys <- setdiff(keys, inactive)
  }
  !isTRUE(all.equal(saved$parameters[keys], live$parameters[keys], tolerance = 0))
}

stage_spending <- function(result) {
  info <- result$data$boundaries$information
  native <- result$data$native
  spent <- if (result$specification$engine == "gsDesign") {
    cumsum(native$upper$spend)
  } else native$alphaSpent
  if (length(spent) != length(info) || !all(is.finite(spent))) return(NULL)
  data.frame(information = info, alpha = spent)
}

survival_profile_data <- function(starts, control, treatment, horizon) {
  time <- sort(unique(c(seq(0, horizon, length.out = 140), starts)))
  interval <- findInterval(time, starts)
  cumulative <- function(hazard) {
    previous <- c(0, cumsum(diff(starts) * head(hazard, -1)))
    previous[interval] + hazard[interval] * (time - starts[interval])
  }
  rbind(data.frame(time = time, survival = exp(-cumulative(control)), arm = "Control"),
    data.frame(time = time, survival = exp(-cumulative(treatment)), arm = "Treatment"))
}

survival_profile_plot <- function(data, loc = identity) {
  ggplot2::ggplot(data, ggplot2::aes(x = .data$time, y = .data$survival, colour = .data$arm)) +
    ggplot2::geom_line(linewidth = 1) +
    ggplot2::scale_colour_manual(labels = loc, values = c(Control = "#4b6178", Treatment = "#008c95")) +
    ggplot2::scale_y_continuous(labels = percent_label, limits = c(0, 1)) +
    ggplot2::labs(x = loc("Follow-up time (study units)"), y = loc("Survival probability"), colour = NULL) +
    analysis_theme()
}

scenario_plot_data <- function(batch) {
  rows <- lapply(names(batch$data$results), function(id) {
    result <- batch$data$results[[id]]
    params <- batch$data$projects[[id]]$parameters
    metrics <- if (result$project$workflow == "fixed_simulation") {
      c("Rejection probability (%)" = 100 * result$data$estimate)
    } else c("Total required enrollment" = result$data$n_total, "Achieved power (%)" = 100 * result$data$achieved_power)
    data.frame(effect = params$effect, target = params$power, metric = names(metrics),
      value = unname(metrics),
      lower = if (is.null(result$data$lower)) NA_real_ else result$data$lower,
      upper = if (is.null(result$data$upper)) NA_real_ else result$data$upper)
  })
  do.call(rbind, rows)
}

server <- function(input, output, session) {
  value <- function(x, default) if (is.null(x)) default else x
  language <- reactive(value(input$language, "en"))
  loc <- function(text) translated(text, language())
  diagnostic <- function(message) localized_diagnostic(message, language())
  notify_error <- function(e) showNotification(diagnostic(conditionMessage(e)), type = "error")
  safe <- function(expr) tryCatch(expr, error = function(e)
    validate(shiny::need(FALSE, diagnostic(conditionMessage(e)))))
  calculation_issue <- function(message, title = "Calculation could not be completed") {
    div(class = "otd-calculation-issue", role = "alert", strong(loc(title)), p(diagnostic(message)))
  }
  fixed_parameters <- reactive(list(endpoint=value(input$endpoint,"normal"), effect=value(input$effect,.5),
    sd=value(input$sd,1), p_control=value(input$pcontrol,.3), alpha=value(input$alpha,.05),
    power=value(input$power,.8), alternative=value(input$alternative,"two.sided")))
  specification <- reactive(safe(do.call(trial_spec,fixed_parameters())))
  information <- reactive({
    fractions<-suppressWarnings(as.numeric(strsplit(value(input$information,"0.5,1"),",",fixed=TRUE)[[1]]))
    validate(shiny::need(length(fractions)>=2 && length(fractions)<=10,loc("App supports 2 to 10 information looks.")))
    fractions
  })
  seq_parameters <- reactive(list(information=information(), alpha=value(input$gsalpha,.025),
    power=value(input$power,.8), spending=value(input$spending,"OF"), futility=value(input$futility,"none")))
  survival_parameters <- reactive(list(hazard_ratio=value(input$hr,.7), median_control=value(input$median,12),
    accrual=value(input$accrual,18), followup=value(input$followup,12), dropout=value(input$dropout,0),
    dropout_time=value(input$dropouttime,12), alpha=value(input$gsalpha,.025)))
  mean_parameters<-reactive(list(hypothesis=value(input$mean_hypothesis,"noninferiority"),effect=value(input$mean_effect,0),sd=value(input$mean_sd,1),
    alpha=value(input$mean_alpha,.025),power=value(input$mean_power,.8),alternative=if(value(input$mean_hypothesis,"noninferiority")=="equivalence")"greater" else value(input$mean_direction,"greater"),
    margin=value(input$mean_margin,.3),lower=value(input$mean_lower,-.3),upper=value(input$mean_upper,.3)))
  mean_plan<-reactive(trial_project("means_design",c(mean_parameters(),list(allocation_ratio=value(input$mean_ratio,2),
    n_control=if(value(input$mean_existing,FALSE))value(input$mean_nc,100) else NULL,
    n_treatment=if(value(input$mean_existing,FALSE))value(input$mean_nt,200) else NULL)),"Normal margin design"))
  mean_mc<-reactive(trial_project("means_simulation",c(mean_parameters(),list(n_control=value(input$mean_nc,100),n_treatment=value(input$mean_nt,200),
    nsim=value(input$nsim,1000),seed=value(input$seed,2026))),"Normal margin-test simulation"))
  nph_project<-reactive({
    parse<-function(x)as.numeric(strsplit(x,",",fixed=TRUE)[[1]])
    trial_project("nonph_simulation",list(times=parse(value(input$nph_times,"0,6")),lambda_control=parse(value(input$nph_control,"0.06,0.06")),
      lambda_treatment=parse(value(input$nph_treatment,"0.06,0.03")),n_total=value(input$nph_n,200),events=value(input$nph_events,100),
      allocation_treatment=value(input$nph_at,1),allocation_control=value(input$nph_ac,1),accrual=value(input$nph_accrual,12),
      dropout=value(input$nph_dropout,0),dropout_time=value(input$nph_dropout_time,12),alpha=value(input$nph_alpha,.025),
      nsim=value(input$nsim,1000),seed=value(input$seed,2026)),"Non-PH survival profiles")
  })
  make_project <- function(workflow, parameters, title) trial_project(workflow,parameters,title)
  boundary_project <- reactive(make_project("sequential_design",
    c(list(engine = value(input$engine, "gsDesign")), seq_parameters()), "Sequential boundaries"))
  sequential_enrollment_project <- reactive(make_project("sequential_means",
    c(list(effect = value(input$effect, .5), sd = value(input$sd, 1)), seq_parameters()), "Sequential enrollment"))
  adaptive_project <- reactive({
    if (value(input$endpoint, "normal") != "normal") stop("Adaptive means simulation requires the Normal mean endpoint.")
    make_project("adaptive_simulation", list(effect = value(input$effect, .5),
      sd = value(input$sd, 1), stage1 = value(input$stage1, 80), planned_total = value(input$planned, 160),
      min_stage2 = value(input$min2, 40), max_stage2 = value(input$max2, 240), target_cp = value(input$targetcp, .8),
      alpha = value(input$gsalpha, .025), power = value(input$power, .8), nsim = value(input$nsim, 1000),
      seed = value(input$seed, 2026)), "Adaptive inverse-normal simulation")
  })
  survival_plan_project <- reactive(make_project("survival_design",
    c(survival_parameters(), list(power = value(input$power, .8))), "Survival planning"))
  survival_sim_project <- reactive(make_project("survival_simulation", c(survival_parameters(),
    list(n_per_arm = value(input$n, 64), events = if (value(input$events, 0) == 0) NULL else input$events,
      nsim = value(input$nsim, 1000), seed = value(input$seed, 2026), null = value(input$survnull, FALSE))),
    "Survival Monte Carlo"))
  fixed_sim_project <- reactive(make_project("fixed_simulation", c(fixed_parameters(),
    list(n_per_arm = value(input$n, 64), nsim = value(input$nsim, 1000), seed = value(input$seed, 2026),
      null = value(input$null, TRUE), binary_test = if (value(input$endpoint, "normal") == "binary")
        value(input$binary_test, "score") else "score")), "Fixed trial Monte Carlo"))
  example_project <- reactive(make_project("example", list(id = input$example,
    nsim = value(input$nsim, 1000), seed = value(input$seed, 2026)), paste("Example", input$example)))

  planning<-reactiveValues(fixed=NULL,power=NULL,seq=NULL,seqsample=NULL,survival=NULL,comparison=NULL,means=NULL)
  planning_errors<-reactiveValues()
  eager<-function(key,expression)tryCatch({
    answer<-force(expression);planning[[key]]<-answer;planning_errors[[key]]<-NULL
  },error=function(e){planning_errors[[key]]<-conditionMessage(e);notify_error(e)})
  planned<-function(key){
    validate(shiny::need(is.null(planning_errors[[key]]), diagnostic(planning_errors[[key]])))
    planning[[key]]
  }
  live_advanced <- reactive(advanced_project(input))
  observeEvent(input$advanced_go, {
    eager("advanced", execute_project(live_advanced()))
    if (is.null(planning_errors$advanced)) updateSelectInput(session, "report_source", selected = "advanced")
  })
  output$advanced_summary <- renderUI({
    if (!is.null(planning_errors$advanced))
      return(calculation_issue(planning_errors$advanced, translated("Check the inputs", language())))
    x <- planning$advanced
    advanced_result(x, project_changed(x$project, live_advanced()), language())
  })
  portuguese <- reactive(identical(input$language, "pt-BR"))
  tr <- function(en, pt) if (portuguese()) pt else translated(en, language())
  display_table <- function(data) {
    if (!is.null(data)) names(data) <- loc(names(data))
    data
  }
  job_parts <- function(message) {
    # A background worker uses "failed <detail>". Foreground jobs use
    # "Failed: <detail>". Split once to preserve punctuation in the detail.
    if (startsWith(message, "failed ")) {
      return(list(state = "Failed", detail = substring(message, 8)))
    }
    separator <- regexpr(": ", message, fixed = TRUE)
    if (separator < 0) return(list(state = trimws(message), detail = ""))
    list(state = substr(message, 1, separator - 1), detail = substring(message, separator + 2))
  }
  job_detail <- function(job) {
    if (job$state %in% c("Failed", "Cancellation failed")) diagnostic(job$detail) else loc(job$detail)
  }
  job_label <- function(message) {
    if (language() == "en") return(message)
    job <- job_parts(message)
    if (!nzchar(job$detail)) return(loc(job$state))
    paste(loc(job$state), job_detail(job), sep = " · ")
  }
  localized_rows <- function(fields, label) {
    names(fields) <- loc(names(fields))
    summary_rows(fields, loc(label))
  }
  live_study <- reactive(planner_project(input))
  observeEvent(input$sp_calculate, {
    eager("planner", execute_project(live_study()))
    if (is.null(planning_errors$planner)) {
      updateSelectInput(session, "report_source", selected = "planner")
      updateSelectInput(session, "check_scope", selected = "planner")
    }
  })
  output$sp_results <- renderUI({
    pt <- portuguese()
    if (!is.null(planning_errors$planner)) return(calculation_issue(planning_errors$planner,
      tr("Check the inputs", "Confira os parâmetros")))
    x <- planning$planner
    if (is.null(x)) return(empty_result(
      tr("Plan your study", "Planeje seu estudo"),
      tr("Choose a method and select Calculate plan.", "Escolha um método e clique em Calcular plano.")))
    planner_result(x, project_changed(x$project, live_study()), pt, language() == "es")
  })
  output$design_checks <- renderUI({
    pt <- portuguese()
    if (identical(input$check_scope, "planner")) {
      x <- planning$planner
      if (is.null(x)) return(helpText(tr("Calculate a study plan first.", "Calcule um plano primeiro.")))
      tagList(strong(planner_title(x$project$workflow, pt, language() == "es")),
        if (project_changed(x$project, live_study())) helpText(tr("Outdated plan", "Plano desatualizado")),
        check_panel(x, pt, language() == "es"))
    } else {
      check_panel(dashboard_plan(), pt, language() == "es")
    }
  })
  fixed<-reactive(planned("fixed"));power_result<-reactive(planned("power"))
  seq<-reactive(planned("seq"));seqsample<-reactive(planned("seqsample"));surv<-reactive(planned("survival"))
  loss_fraction <- reactive(value(input$loss_pct, 0) / 100)
  sizing_parameters <- reactive({
    pars <- fixed_parameters()
    if (!identical(loss_fraction(), 0)) pars$loss <- loss_fraction()
    pars
  })
  calibration_project <- reactive(make_project("fixed_calibration",
    c(fixed_parameters(), list(n_per_arm = value(input$n, 64))), "Binary calibration"))
  fisher_project <- reactive(make_project("fixed_fisher",
    c(sizing_parameters(), list(max_n = value(input$fisher_limit, 300))), "Fisher sample size"))
  observeEvent(input$calibrate, eager("calibration", execute_project(calibration_project())))
  observeEvent(input$plan_fisher, eager("fisher", execute_project(fisher_project())))
  recruitment_note <- function(d) {
    if (!is.null(d$loss)) p(sprintf(switch(language(),
      "pt-BR" = "Com perdas previstas de %s, recrute %s por braço (%s no total). O poder pressupõe participantes avaliáveis. Aumentar a amostra não corrige o viés por dados ausentes.",
      es = "Con pérdidas previstas del %s, reclute %s por brazo (%s en total). La potencia supone participantes evaluables. Ampliar la muestra no corrige el sesgo por datos faltantes.",
      "With %s expected losses, recruit %s per arm (%s total). Power assumes the evaluable counts. Inflation cannot correct missing-data bias."),
      percent_label(d$loss), number_label(d$recruit_per_arm), number_label(d$recruit_total)))
  }
  output$exact_results <- renderUI({
    a <- planning$calibration
    b <- planning$fisher
    tagList(
      if (!is.null(planning_errors$calibration)) calculation_issue(planning_errors$calibration, loc("Calibration failed"))
      else if (!is.null(a)) result_card(loc("Binary calibration"), loc("Rejection probability at fixed enrollment"), "table",
        snapshot_status(project_changed(a$project, calibration_project()), loc),
        div(class = "otd-table-wrap", tableOutput("exact_table")),
        p(loc("Null rejection is evaluated at the specified control risk. The score test can exceed nominal alpha."))),
      if (!is.null(planning_errors$fisher)) calculation_issue(planning_errors$fisher, loc("Fisher planning failed"))
      else if (!is.null(b)) result_card(loc("Fisher sample size"), loc("First qualifying equal-arm design"), "calculator",
        snapshot_status(project_changed(b$project, fisher_project()), loc),
        p(strong(paste(number_label(b$data$n_per_arm), loc("evaluable participants per arm"))),
          paste0(" (", number_label(b$data$n_total), loc(" total) for "), percent_label(b$data$achieved_power),
            loc(" power at target "), percent_label(b$specification$power), ".")),
        p(paste(loc("Equality-null rejection"), percent_label(b$data$null_rejection),
          loc("at control risk"), percent_label(b$data$null_risk))),
        recruitment_note(b$data),
        p(loc("Power may decrease at larger sizes. Recheck any revised enrollment."))))
  })
  output$exact_table <- renderTable(display_table(result_table(req(planning$calibration))), digits = 5)
  mc_count <- reactive(mc_replications(value(input$mc_width, 1) / 100))
  output$mc_advice <- renderUI(tryCatch({
    n <- mc_count()
    p(paste(number_label(n), loc("replications per scenario.")),
      if (n > 100000) loc("Above the app limit. Use the R API or choose a wider interval."))
  }, error = function(e) calculation_issue(conditionMessage(e))))
  observeEvent(input$apply_mc, tryCatch({
    n <- mc_count()
    if (n > 100000) stop("Suggested count exceeds the 100,000 replication limit.")
    updateNumericInput(session, "nsim", value = n)
  }, error = notify_error))
  observeEvent(input$calculate,{
    parameters<-fixed_parameters();n<-value(input$n,64)
    eager("fixed",execute_project(make_project("fixed_sample_size",sizing_parameters(),"Fixed trial sample size")))
    eager("power",execute_project(make_project("fixed_power",c(parameters,list(n_per_arm=n)),"Fixed trial power")))
  })
  observeEvent(input$sequential, eager("seq", execute_project(boundary_project())))
  observeEvent(input$seqsample, eager("seqsample", {
    validate(shiny::need(value(input$endpoint, "normal") == "normal",
      loc("Integer mean enrollment requires the Normal mean endpoint.")))
    execute_project(sequential_enrollment_project())
  }))
  observeEvent(input$survival, eager("survival", execute_project(survival_plan_project())))
  results <- reactiveValues(sim=NULL,adaptive=NULL,survsim=NULL,imported=NULL,example=NULL,means_mc=NULL,nonph=NULL)
  active_job <- reactiveVal(NULL); job_message <- reactiveVal("Idle")
  launch_body <- function(project, destination) {
    previous <- active_job()
    if (!is.null(previous) && simulation_status(previous$handle)$state=="running") {
      showNotification(loc("Cancel or finish the active simulation before starting another."),type="message"); return(invisible(NULL))
    }
    count <- value(project$parameters$nsim,1000)
    if (count>100000) {showNotification(loc("App limit: 100,000 replications per job. Use the R API for larger runs."),type="error"); return(invisible(NULL))}
    tryCatch({
      handle <- start_simulation(project)
      active_job(list(handle=handle,destination=destination))
      job_message(paste("Running:",project$title))
    },error=function(e) {job_message(paste("Failed:",conditionMessage(e)));notify_error(e)})
  }
  launch <- function(project, destination) tryCatch(launch_body(project,destination),
    error=function(e){job_message(paste("Failed:",conditionMessage(e)));notify_error(e)})
  harvest_job <- function() {
    current <- active_job(); if(is.null(current)) return(invisible(NULL))
    status <- simulation_status(current$handle)
    if(status$state=="running") return(invisible(NULL))
    if(status$state=="completed") {
      if (current$destination == "imported" && !identical(current$handle$project, opened())) {
        job_message(paste("Completed:", current$handle$project$title, "(opened project changed)"))
      } else {
        answer <- collect_simulation(current$handle)
        if (current$destination == "batch") batch(answer) else results[[current$destination]] <- answer
        job_message(paste("Completed:", current$handle$project$title))
      }
    } else job_message(paste(status$state,value(status$message,"")))
    active_job(NULL)
  }
  observe({invalidateLater(300,session);harvest_job()})
  observeEvent(input$cancel,{
    current<-active_job();if(!is.null(current))tryCatch({cancel_simulation(current$handle);harvest_job()},
      error=function(e){job_message(paste("Cancellation failed:",conditionMessage(e)));notify_error(e)})
  })
  session$onSessionEnded(function(){current<-isolate(active_job());if(!is.null(current))cancel_simulation(current$handle)})
  observeEvent(input$simulate, launch(fixed_sim_project(), "sim"))
  observeEvent(input$adaptive, launch(adaptive_project(), "adaptive"))
  observeEvent(input$survsim, launch(survival_sim_project(), "survsim"))
  observeEvent(input$mean_calculate,eager("means",execute_project(mean_plan())))
  observeEvent(input$mean_simulate,launch(mean_mc(),"means_mc"))
  observeEvent(input$nph_simulate,launch(nph_project(),"nonph"))
  output$mean_result<-renderPrint(print_technical(planned("means")))
  output$mean_mc_result<-renderPrint(print_technical(results$means_mc))
  output$nph_result<-renderPrint(print_technical(results$nonph))
  sim<-reactive(results$sim);adaptive<-reactive(results$adaptive);survsim<-reactive(results$survsim)
  batch<-reactiveVal(NULL)
  comparison<-reactive({x<-batch();if(is.null(x))return(NULL);x$data$summary})
  grid_projects<-reactive({
    parse<-function(x){v<-suppressWarnings(as.numeric(strsplit(x,",",fixed=TRUE)[[1]]));
      if(!length(v)||any(!is.finite(v)))stop("Provide comma-separated finite scenario values.");unique(v)}
    simulated<-value(input$grid_simulate,FALSE)
    args<-fixed_parameters()
    if(simulated)args<-c(args,list(n_per_arm=value(input$n,64),nsim=value(input$nsim,1000),
      seed=value(input$seed,2026),null=value(input$grid_null,TRUE)))
    projects<-scenario_grid(trial_project(if(simulated)"fixed_simulation" else "fixed_sample_size",args),
      list(effect=parse(value(input$grid_effects,"0.3,0.5")),power=parse(value(input$grid_powers,"0.8,0.9"))),max_scenarios=36)
    if(simulated&&length(projects)*value(input$nsim,1000)>100000)stop("App limit: 100,000 total batch replications.")
    projects
  })
  observeEvent(input$compare,tryCatch({
    projects<-grid_projects()
    if(value(input$grid_simulate,FALSE)){
      previous<-active_job()
      if(!is.null(previous)&&simulation_status(previous$handle)$state=="running")stop("Cancel or finish the active simulation first.")
      handle<-start_scenarios(projects)
      active_job(list(handle=handle,destination="batch"));job_message("Running: scenario sensitivity analysis")
    } else batch(run_scenarios(projects))
  }, error = notify_error))
  output$comparison_csv<-downloadHandler(filename=function()"OpenTrialDesign-scenarios.csv",content=function(file){
    req(batch());utils::write.csv(batch()$data$summary,file,row.names=FALSE)})
  output$comparison_bundle<-downloadHandler(filename=function()"OpenTrialDesign-scenarios.zip",content=function(file){req(batch());export_bundle(batch(),file,include_report=FALSE)})
  observeEvent(input$runexample, launch(example_project(), "example"))
  example<-reactive(results$example)
  opened<-reactiveVal(NULL); import_error<-reactiveVal(NULL)
  observeEvent(input$project_file,{
    tryCatch({
      project <- read_project(input$project_file$datapath)
      if (!identical(project, opened())) results$imported <- NULL
      opened(project)
      import_error(NULL)
    }, error = function(e) {
      opened(NULL)
      results$imported <- NULL
      import_error(conditionMessage(e))
      notify_error(e)
    })
  })
  observeEvent(input$runproject,{
    req(opened());p<-opened()
    if(p$workflow %in% c("recruitment_simulation","fixed_simulation","adaptive_simulation","survival_simulation","example","means_simulation","nonph_simulation"))launch(p,"imported")
    else tryCatch({results$imported<-execute_project(p)},error = notify_error)
  })
  selected <- reactive(switch(value(input$report_source, "fixed"),
    advanced = planning$advanced, planner = planning$planner, fixed = planning$fixed, power = planning$power, calibration = planning$calibration, fisher = planning$fisher, seq = planning$seq, seqsample = planning$seqsample,
    adaptive = adaptive(), survival = planning$survival, sim = sim(), survsim = survsim(),
    imported = if (identical(results$imported$project, opened())) results$imported,
    example = example(), means = planning$means, means_mc = results$means_mc, nonph = results$nonph))
  dashboard_plan <- reactive(safe(sample_size(specification())))

  metric_value <- function(value, description) {
    tagList(span(class = "otd-metric-value", value), span(class = "otd-muted", description))
  }
  current_project <- reactive(opened())
  output$header_project <- renderText(tr("Working design", "Estudo atual"))
  output$dashboard_project <- renderUI(metric_value(tr("Working design", "Estudo atual"), tr("Live configuration", "Configuração atual")))

  output$dashboard_design <- renderUI({
    spec <- tryCatch(specification(), shiny.silent.error = function(e) NULL)
    if (is.null(spec)) return(metric_value(tr("Needs review", "Revisar"), tr("Check design assumptions", "Verifique as premissas")))
    metric_value(tr("Configured", "Configurado"), tr("Two-arm, equal allocation", "Dois braços, alocação igual"))
  })
  output$dashboard_sample <- renderUI({
    plan <- tryCatch(dashboard_plan(), shiny.silent.error = function(e) NULL)
    if (is.null(plan)) return(metric_value(tr("Unavailable", "Indisponível"), tr("Check design assumptions", "Verifique as premissas")))
    metric_value(paste("N =", number_label(plan$data$n_total)),
      paste(number_label(plan$data$n_per_arm), tr("per arm · live estimate", "por braço · estimativa atual")))
  })
  output$job_active <- reactive(!is.null(active_job()))
  outputOptions(output, "job_active", suspendWhenHidden = FALSE)
  output$dashboard_simulation <- renderUI({
    message <- job_message()
    if (identical(message, "Idle")) return(metric_value(tr("Idle", "Inativa"), tr("No active job", "Nenhuma tarefa ativa")))
    job <- job_parts(message)
    metric_value(loc(job$state), if (nzchar(job$detail)) job_detail(job) else loc("Most recent job"))
  })

  output$dashboard_overview <- renderUI(localized_rows(fixed_design_summary(specification(), language()), tr("Live study design", "Desenho atual")))
  output$dashboard_arm <- renderUI({
    plan <- tryCatch(dashboard_plan(), shiny.silent.error = function(e) NULL)
    if (is.null(plan)) metric_value(tr("Unavailable", "Indisponível"), tr("Check design assumptions", "Verifique as premissas"))
    else metric_value(number_label(plan$data$n_per_arm), tr("Live estimate", "Estimativa atual"))
  })
  output$dashboard_target <- renderUI({
    spec <- tryCatch(specification(), shiny.silent.error = function(e) NULL)
    if (is.null(spec)) metric_value(tr("Unavailable", "Indisponível"), tr("Check design assumptions", "Verifique as premissas"))
    else metric_value(percent_label(spec$power), tr("Live target", "Meta atual"))
  })
  output$dashboard_achieved <- renderUI({
    plan <- tryCatch(dashboard_plan(), shiny.silent.error = function(e) NULL)
    if (is.null(plan)) metric_value(tr("Unavailable", "Indisponível"), tr("Check design assumptions", "Verifique as premissas"))
    else metric_value(percent_label(plan$data$achieved_power), tr("At the live enrollment estimate", "Na amostra estimada"))
  })

  output$dashboard_power <- renderPlot(fixed_power_plot(dashboard_plan(), language()),
    alt = function() fixed_power_alt(dashboard_plan(), loc), execOnResize = TRUE)

  output$has_fixed_plan <- reactive(!is.null(planning$fixed))
  outputOptions(output, "has_fixed_plan", suspendWhenHidden = FALSE)

  output$fixed_result_summary <- renderUI({
    plan <- planning$fixed
    evaluation <- planning$power
    failure <- planning_errors$fixed
    evaluation_failure <- planning_errors$power
    if (is.null(plan)) {
      return(tagList(
        if (!is.null(failure)) calculation_issue(failure),
        empty_result(loc("No sample size calculation yet"),
          loc("Set the study parameters and select Calculate design to see the required enrollment and power."))))
    }

    spec <- plan$specification
    stale <- fixed_inputs_changed(fixed_parameters(), value(input$n, 64), plan, evaluation) ||
      !isTRUE(all.equal(value(plan$data$loss, 0), loss_fraction(), tolerance = 0))
    alternative <- loc(fixed_hypothesis(spec$alternative))
    endpoint <- loc(if (spec$endpoint == "normal") "mean difference" else "response probability difference")
    tagList(
      div(class = "otd-result-state", role = "status",
        if (stale) span(class = "otd-state-pill is-stale", decorative_icon("clock"), loc("Outdated"))
        else span(class = "otd-state-pill is-ready", decorative_icon("check"), loc("Calculated")),
        if (stale) loc("Inputs have changed. Calculate design to refresh these frozen results.")
        else loc("Frozen results from the last successful calculation.")),
      if (!is.null(failure)) calculation_issue(failure),
      div(class = "otd-sample-metrics",
        fixed_kpi(loc("Total required sample size"), number_label(plan$data$n_total), "users", "blue"),
        fixed_kpi(loc("Required participants per arm"), number_label(plan$data$n_per_arm), "user-group", "teal"),
        fixed_kpi(loc("Achieved power"), percent_label(plan$data$achieved_power), "chart-simple", "green"),
        fixed_kpi(loc("Target power"), percent_label(spec$power), "bullseye", "violet")),
      div(class = "otd-interpretation",
        tags$h3(loc("Interpretation")),
        recruitment_note(plan$data),
        p(sprintf(switch(language(),
          "pt-BR" = "Com %s participantes por braço, o teste %s tem poder de %s para detectar a %s de %s com α = %s.",
          es = "Con %s participantes por brazo, la prueba %s tiene una potencia de %s para detectar la %s de %s con α = %s.",
          "With %s participants per arm, the %s test has %s analytical power to detect the assumed %s of %s at α = %s."),
          number_label(plan$data$n_per_arm), alternative, percent_label(plan$data$achieved_power),
          endpoint, number_label(spec$effect), number_label(spec$alpha))),
        if (spec$endpoint == "binary")
          p(loc("Power uses the asymptotic normal approximation without a continuity correction."),
            if (isTRUE(plan$diagnostics$sparse)) loc("Expected counts at the calculated enrollment are sparse. See the frozen diagnostics in Technical details.")),
        if (!is.null(evaluation_failure)) {
          calculation_issue(evaluation_failure, loc("Power at configured enrollment"))
        } else if (!is.null(evaluation)) {
          p(class = "otd-evaluated-power",
            strong(loc("Power at configured enrollment")),
            sprintf(switch(language(), "pt-BR" = "%s com %s participantes por braço.",
              es = "%s con %s participantes por brazo.", "%s with %s participants per arm."),
              percent_label(evaluation$data$power), number_label(evaluation$data$n_per_arm)))
        }))
  })

  output$fixed_method <- renderUI({
    plan <- planning$fixed
    if (is.null(plan)) return(helpText(loc("Calculate the design to see its method, assumptions and full-precision values.")))
    spec <- plan$specification
    evaluation <- planning$power
    numbers <- c("Required participants per arm" = plan$data$n_per_arm,
      "Total required sample size" = plan$data$n_total,
      "Continuous enrollment solution per arm" = plan$data$unrounded_n_per_arm,
      "Achieved power" = plan$data$achieved_power, "Target power" = spec$power,
      "Total alpha" = spec$alpha, "Treatment minus control effect" = spec$effect,
      if (spec$endpoint == "normal") c("Common standard deviation" = spec$sd)
      else c("Control response probability" = spec$p_control))
    if (!is.null(evaluation) && is.null(planning_errors$power)) {
      numbers <- c(numbers, "Configured participants per arm" = evaluation$data$n_per_arm,
        "Power at configured enrollment" = evaluation$data$power)
    }
    tagList(
      tags$h3(loc("Method and assumptions")),
      p(paste(loc(plan$provenance$method), "·", paste(plan$provenance$engine, collapse = ", "))),
      p(paste(loc("Hypothesis"), loc(fixed_hypothesis(spec$alternative)), sep = " — ")),
      tags$ul(lapply(loc(plan$provenance$assumptions), tags$li)),
      p(class = "otd-field-help", paste(loc("Validation"), loc(plan$provenance$validation), sep = " — ")),
      tags$h3(loc("Full-precision values")),
      div(class = "otd-table-wrap", tags$table(class = "table",
        tags$tbody(lapply(names(numbers), function(label) {
          tags$tr(tags$th(scope = "row", loc(label)), tags$td(sprintf("%.17g", numbers[[label]])))
        })))),
      tags$h3(loc("Result table")))
  })
  output$fixed_power_curve <- renderPlot({
    req(planning$fixed)
    fixed_power_plot(planning$fixed, language())
  }, alt = function() fixed_power_alt(planning$fixed, loc), execOnResize = TRUE)

  workflow_summary <- function(entries, empty_title, instruction) {
    populated <- Filter(function(entry) !is.null(entry$result) || !is.null(entry$error), entries)
    if (!length(populated)) return(empty_result(empty_title, instruction))
    tagList(lapply(populated, function(entry) {
      result <- entry$result
      tagList(
        if (!is.null(entry$error)) calculation_issue(entry$error, loc(entry$title)),
        if (!is.null(result)) {
          stale <- project_changed(result$project, entry$live())
          table <- if (entry$show_table) tryCatch(result_table(result), error = function(e) NULL)
          result_card(loc(entry$title), paste(result$provenance$engine, collapse = " · "), "chart-simple",
            snapshot_status(stale, loc),
            p(class = "otd-field-help", loc(result$provenance$method)),
            if (!is.null(entry$details)) entry$details(result),
            if (!is.null(table) && nrow(table)) scientific_table(table, entry$title, loc))
        })
    }))
  }
  planning_entry <- function(key, title, live, details = NULL, show_table = TRUE) {
    list(title = title, result = planning[[key]], error = planning_errors[[key]],
      live = live, details = details, show_table = show_table)
  }
  simulation_entry <- function(key, title, live, details = NULL, show_table = TRUE) {
    list(title = title, result = results[[key]], live = live, details = details, show_table = show_table)
  }

  output$design_summary <- renderUI(localized_rows(fixed_design_summary(specification(), language()), "Live study design"))
  output$simulation_design <- renderUI(localized_rows(
    c(fixed_design_summary(specification(), language()), "Participants per arm" = number_label(value(input$n, 64))),
    "Live fixed simulation design"))

  boundary_details <- function(result) {
    bounds <- result$data$boundaries
    spent <- stage_spending(result)
    div(class = "otd-results-group",
      div(class = "otd-local-metrics",
        fixed_kpi(loc("Analyses including final"), nrow(bounds), "layer-group", "blue"),
        fixed_kpi(loc("One-sided efficacy alpha"), percent_label(result$specification$alpha), "bullseye", "violet")),
      scientific_table(data.frame("Analysis" = seq_len(nrow(bounds)),
        "Information fraction" = percent_label(bounds$information),
        "Efficacy Z" = number_label(bounds$efficacy),
        "Futility Z" = ifelse(is.finite(bounds$futility), number_label(bounds$futility), "—"),
        "Cumulative alpha" = if (is.null(spent)) "—" else percent_label(spent$alpha), check.names = FALSE),
        "Stage-by-stage stopping values", loc),
      p(loc("Stop for efficacy when the test statistic reaches the upper boundary."),
        switch(result$specification$futility, binding = loc("The futility rule is binding and must be followed."),
          nonbinding = loc("The futility rule is nonbinding."), none = loc("No interim futility boundary is configured."))))
  }
  enrollment_details <- function(result) {
    div(class = "otd-local-metrics",
      fixed_kpi(loc("Total enrollment"), number_label(result$data$n_total), "users", "blue"),
      fixed_kpi(loc("Per arm"), number_label(result$data$n_per_arm), "user-group", "teal"),
      fixed_kpi(loc("Achieved power"), percent_label(result$data$achieved_power), "bullseye", "green"))
  }
  output$sequential_summary <- renderUI(workflow_summary(
    list(planning_entry("seq", "Sequential boundaries", boundary_project, boundary_details, FALSE),
      planning_entry("seqsample", "Recalibrated integer enrollment", function() {
        if (value(input$endpoint, "normal") == "normal") sequential_enrollment_project()
      }, enrollment_details, FALSE)),
    loc("No sequential design yet"), loc("Calculate boundaries or plan integer enrollment to view results.")))
  output$sequential_spending_plot <- renderPlot({
    req(planning$seq)
    spending <- req(stage_spending(planning$seq))
    ggplot2::ggplot(spending, ggplot2::aes(x = .data$information, y = .data$alpha)) +
      ggplot2::geom_line(colour = "#008C95", linewidth = 1) +
      ggplot2::geom_point(colour = "#008C95", size = 2.7) +
      ggplot2::scale_x_continuous(labels = percent_label) +
      ggplot2::scale_y_continuous(labels = percent_label) +
      ggplot2::labs(x = loc("Information fraction"), y = loc("Cumulative one-sided alpha")) + analysis_theme()
  }, alt = function() loc("Cumulative one-sided efficacy alpha spent at each planned information fraction."))
  output$adaptive_summary <- renderUI(workflow_summary(
    list(simulation_entry("adaptive", "Adaptive simulation", adaptive_project, function(result) {
      spec <- result$specification
      localized_rows(c("Stage one enrollment" = number_label(spec$stage1),
        "Initially planned total" = number_label(spec$planned_total),
        "Stage two enrollment bounds" = paste(spec$min_stage2, loc("to"), spec$max_stage2),
        "Conditional power target" = percent_label(spec$target_cp)),
        "Frozen adaptive configuration")
    })), loc("No adaptive simulation results"), loc("Start the adaptive simulation to estimate its operating characteristics.")))
  output$adaptive_plot <- renderPlot({
    req(results$adaptive)
    plot_design(results$adaptive) + analysis_theme()
  }, alt = function() loc("Rejection probabilities for the equality null and alternative with exact 95 percent Monte Carlo intervals."))
  output$survival_summary <- renderUI(workflow_summary(
    list(planning_entry("survival", "Survival study plan", survival_plan_project, function(result) {
      native <- result$data$native
      labels <- c("Required events (continuous)" = "eventsFixed",
        "Estimated total enrollment (continuous)" = "nFixed", "Planned duration (study units)" = "studyDuration")
      fields <- lapply(labels, function(field) {
        values <- native[[field]]
        values <- values[is.finite(values)]
        if (length(values)) paste(number_label(signif(values, 5)), collapse = ", ") else "Unavailable"
      })
      tagList(localized_rows(fields, "Native rpact survival planning estimates"),
        p(loc("Choose whole events and balanced integer enrollment for simulation. Verify event attainment and power at that enrollment and calendar cap.")))
    }, FALSE), simulation_entry("survsim", "Survival simulation", survival_sim_project)),
    loc("No survival results yet"), loc("Plan the study or start a survival simulation to see results.")))
  output$survival_profiles <- renderPlot({
    req(planning$survival)
    spec <- planning$survival$specification
    hazard <- log(2) / spec$median_control
    survival_profile_plot(survival_profile_data(0, hazard, hazard * spec$hazard_ratio,
      spec$accrual + spec$followup), loc)
  }, alt = function() loc("Model-implied treatment and control survival curves from the frozen exponential planning model."))
  output$nonph_intervals <- renderUI({
    spec <- tryCatch(nph_project()$parameters, error = function(e) NULL)
    if (is.null(spec) || length(spec$times) != length(spec$lambda_control) ||
        length(spec$times) != length(spec$lambda_treatment)) {
      return(helpText(loc("Enter the same number of interval starts, control hazards and treatment hazards.")))
    }
    scientific_table(data.frame(start = spec$times, end = c(spec$times[-1], loc("Unbounded")),
      control_hazard = spec$lambda_control, treatment_hazard = spec$lambda_treatment),
      "Live nonproportional hazard intervals", loc)
  })
  output$nonph_summary <- renderUI(workflow_summary(
    list(simulation_entry("nonph", "Non-proportional hazards simulation", nph_project)),
    loc("No non-proportional hazards results"), loc("Start a simulation to compare the equal-curve null and profile alternative.")))
  output$nonph_profiles <- renderPlot({
    req(results$nonph)
    spec <- results$nonph$specification
    end <- max(spec$times) + spec$accrual
    survival_profile_plot(survival_profile_data(spec$times, spec$lambda_control, spec$lambda_treatment, end), loc)
  }, alt = function() loc("Model-implied survival for treatment and control from the frozen piecewise hazard profiles."))
  output$means_summary <- renderUI(workflow_summary(
    list(planning_entry("means", "Normal margin design", mean_plan, function(result) {
      data <- result$data
      probability <- if (is.na(data$achieved_power)) "Rejection probability" else "Achieved power"
      div(class = "otd-local-metrics",
        fixed_kpi(loc("Treatment enrollment"), number_label(data$n_treatment), "users", "blue"),
        fixed_kpi(loc("Control enrollment"), number_label(data$n_control), "users", "teal"),
        fixed_kpi(loc("Total enrollment"), number_label(data$n_total), "user-group", "violet"),
        fixed_kpi(loc(probability), percent_label(data$rejection_probability), "bullseye", "green"))
    }), simulation_entry("means_mc", "Margin simulation at explicit arm sizes", mean_mc)),
    loc("No margin analysis yet"), loc("Calculate the design or simulate its operating characteristics.")))
  output$means_margin_plot <- renderPlot({
    req(planning$means)
    spec <- planning$means$specification
    boundary <- if (spec$hypothesis == "equivalence") c(spec$lower, spec$upper) else spec$thetaH0
    values <- data.frame(value = c(boundary, spec$effect),
      role = c(rep("Hypothesis boundary", length(boundary)), "Assumed effect"))
    ggplot2::ggplot(values, ggplot2::aes(x = .data$value, y = .data$role, colour = .data$role)) +
      ggplot2::geom_vline(xintercept = 0, linetype = "dotted", colour = "#64748B") +
      ggplot2::geom_point(size = 3.5) +
      ggplot2::scale_colour_manual(values = c("Hypothesis boundary" = "#64748B", "Assumed effect" = "#008C95")) +
      ggplot2::labs(x = loc("Treatment minus control mean"), y = NULL) +
      analysis_theme() + ggplot2::theme(legend.position = "none")
  }, alt = function() loc("The frozen assumed effect and the prespecified hypothesis boundary or equivalence bounds."))
  output$simulation_summary <- renderUI(workflow_summary(
    list(simulation_entry("sim", "Fixed trial simulation", fixed_sim_project, function(result) {
      data <- result$data
      label <- if (isTRUE(result$project$parameters$null)) "Type I error at equality null" else "Empirical power"
      div(class = "otd-local-metrics",
        fixed_kpi(loc(label), percent_label(data$estimate), "bullseye", "green"),
        fixed_kpi(loc("Monte Carlo standard error"), percent_label(data$mcse), "chart-line", "teal"),
        fixed_kpi(loc("Exact 95% confidence interval"), paste(percent_label(data$lower), loc("to"), percent_label(data$upper)), "arrows-left-right", "violet"),
        fixed_kpi(loc("Replications"), number_label(data$nsim), "clone", "blue"),
        fixed_kpi(loc("Rejections"), number_label(data$rejections), "check", "blue"),
        if (data$rejections %in% c(0, data$nsim))
          p(class = "otd-field-help", loc("The plug-in MCSE is zero at the observed boundary. Use the exact interval to assess Monte Carlo uncertainty.")))
    }, FALSE)),
    loc("No completed simulation"), loc("Start a fixed trial simulation and follow its status in the header.")))
  output$comparison_empty <- renderUI({
    answer <- batch()
    if (is.null(answer)) return(empty_result(loc("No scenario comparison yet"),
      loc("Set the scenario grid and select Compare scenarios.")))
    expected <- tryCatch(grid_projects(), error = function(e) NULL)
    saved <- answer$data$projects
    stale <- !identical(names(saved), names(expected)) || any(vapply(names(saved),
      function(id) project_changed(saved[[id]], expected[[id]]), logical(1)))
    first <- saved[[1]]
    tagList(snapshot_status(stale, loc),
      if (first$workflow == "fixed_simulation") {
        div(class = "otd-note", p(if (isTRUE(first$parameters$null))
          loc("At fixed enrollment, effects and target powers do not change the equality-null data or test. Differences between rows reflect Monte Carlo variation.")
        else loc("At fixed enrollment, target power does not alter the simulation. Compare alternative effects using the marginal confidence intervals.")))
      })
  })
  output$scenario_count <- renderUI({
    tryCatch(p(paste(number_label(length(grid_projects())), loc("scenarios in the current grid."))),
      error = function(e) calculation_issue(conditionMessage(e), loc("Check the scenario grid")))
  })
  output$scenario_heatmap <- renderPlot({
    answer <- req(batch())
    data <- req(scenario_plot_data(answer))
    data <- data[data$metric != "Achieved power (%)", ]
    if (answer$data$projects[[1]]$workflow == "fixed_simulation") {
      return(ggplot2::ggplot(data, ggplot2::aes(x = factor(.data$effect), y = .data$value / 100,
          ymin = .data$lower, ymax = .data$upper)) +
        ggplot2::geom_pointrange(colour = "#008C95",
          position = ggplot2::position_jitter(width = .13, height = 0, seed = 1)) +
        ggplot2::scale_y_continuous(labels = percent_label, limits = c(0, 1)) +
        ggplot2::labs(x = loc("Treatment minus control effect"),
          y = loc("Rejection probability (marginal 95% MC interval)")) + analysis_theme())
    }
    ggplot2::ggplot(data, ggplot2::aes(x = factor(.data$effect), y = factor(.data$target), fill = .data$value)) +
      ggplot2::geom_tile(colour = "white") +
      ggplot2::scale_fill_gradient(low = "#e3f5f6", high = "#007680") +
      ggplot2::labs(x = loc("Treatment minus control effect"), y = loc("Target power"), fill = loc(data$metric[1])) +
      analysis_theme()
  }, alt = function() loc("Required enrollment by design assumptions, or simulated alternative rejection probabilities with marginal intervals."))
  output$scenario_power_plot <- renderPlot({
    answer <- req(batch())
    data <- scenario_plot_data(answer)
    data <- data[data$metric == "Achieved power (%)", ]
    req(nrow(data) > 0L)
    ggplot2::ggplot(data, ggplot2::aes(x = .data$effect, y = .data$value / 100)) +
      ggplot2::geom_hline(ggplot2::aes(yintercept = .data$target), linetype = "dashed", colour = "#64748B") +
      ggplot2::geom_point(colour = "#008C95", size = 3) +
      ggplot2::facet_wrap(ggplot2::vars(.data$target), labeller = ggplot2::label_both) +
      ggplot2::scale_y_continuous(labels = percent_label) +
      ggplot2::labs(x = loc("Treatment minus control effect"), y = loc("Achieved analytical power")) +
      analysis_theme()
  }, alt = function() loc("Achieved analytical power for each planned scenario. Dashed lines show each panel's target power."))

  output$project_metadata <- renderUI({
    project <- opened()
    answer <- selected()
    if (is.null(project) && is.null(answer)) return(empty_result(loc("No project or result selected"),
      loc("Open a JSON project or run an analysis to view its record.")))
    tagList(
      if (!is.null(project)) localized_rows(c("Opened project" = project$title, "Workflow" = project$workflow,
        "Created with" = project$created_with, "Schema version" = project$schema_version,
        "Context" = "Replay is separate from the live working design"), "Opened project metadata"),
      if (!is.null(answer)) localized_rows(c("Selected result" = answer$kind,
        "Project title" = answer$project$title, "Method" = answer$provenance$method,
        "Engine" = paste(answer$provenance$engine, collapse = ", ")), "Selected result metadata"))
  })
  output$report_summary <- renderUI({
    answer <- selected()
    if (is.null(answer)) return(empty_result(loc("No report source yet"),
      loc("Calculate an analysis and choose it as the report source.")))
    details <- diagnose_design(answer)
    tagList(localized_rows(c("Analysis" = details$kind, "Project" = answer$project$title,
      "Engine" = paste(details$provenance$engine, collapse = ", "),
      "Method" = loc(details$provenance$method), "Project fingerprint" = details$provenance$project_fingerprint,
      "Seed" = details$provenance$seed, "Validation" = loc(details$provenance$validation)), "Report source overview"),
      tags$h3(loc("Assumptions")),
      tags$ul(lapply(loc(details$provenance$assumptions), tags$li)))
  })

  catalog <- utils::read.csv(system.file("examples/catalog.csv", package = "OpenTrialDesign"))
  local_examples <- reactive({
    rows <- catalog
    for (field in c("title", "assumptions", "status")) rows[[field]] <- loc(rows[[field]])
    rows
  })
  filtered_catalog <- reactive({
    search <- trimws(value(input$example_search, ""))
    rows <- local_examples()
    hits <- grepl(tolower(search), tolower(paste(rows$id, rows$title, rows$assumptions,
      catalog$title, catalog$assumptions)), fixed = TRUE)
    rows[hits, , drop = FALSE]
  })
  output$catalog_table <- renderUI({
    matches <- filtered_catalog()
    if (!nrow(matches)) return(empty_result(loc("No matching examples"), loc("Search by an example ID, scientific method or keyword.")))
    rows <- lapply(seq_len(nrow(matches)), function(i) {
      tags$tr(tags$th(scope = "row", matches$id[i]), tags$td(matches$title[i]), tags$td(matches$assumptions[i]),
        tags$td(tags$button(type = "button", class = "btn", `data-example` = matches$id[i],
          `aria-label` = paste(loc("Select"), matches$id[i]), loc("Select"))))
    })
    div(class = "otd-table-wrap", tags$table(class = "table",
      tags$thead(tags$tr(lapply(c("ID", "Example", "Assumptions", "Action"), function(x) tags$th(scope = "col", loc(x))))),
      tags$tbody(rows)))
  })
  output$catalog_selection <- renderUI({
    row <- local_examples()[catalog$id == value(input$example, "TD-001"), , drop = FALSE]
    tags$div(tags$h3(paste(row$id, row$title, sep = " · ")), p(row$assumptions), p(class = "otd-field-help", row$status))
  })
  output$example_summary <- renderUI(workflow_summary(
    list(simulation_entry("example", "Example result", example_project)),
    loc("No example result yet"), loc("Choose an example and execute it to see its results.")))

  output$has_sequential_plot <- reactive(!is.null(planning$seq))
  output$has_spending <- reactive(!is.null(planning$seq) && !is.null(stage_spending(planning$seq)))
  output$has_seqsample <- reactive(!is.null(planning$seqsample))
  output$has_adaptive <- reactive(!is.null(results$adaptive))
  output$has_survival_plan <- reactive(!is.null(planning$survival))
  output$has_nonph <- reactive(!is.null(results$nonph))
  output$has_means_plan <- reactive(!is.null(planning$means))
  output$has_simulation_plot <- reactive(!is.null(results$sim))
  output$has_comparison <- reactive(!is.null(batch()))
  output$has_scenario_heatmap <- reactive({
    if (is.null(batch())) return(FALSE)
    !isTRUE(batch()$data$projects[[1]]$parameters$null)
  })
  output$has_scenario_power <- reactive(!is.null(batch()) &&
    identical(batch()$data$projects[[1]]$workflow, "fixed_sample_size"))
  for (id in c("has_sequential_plot", "has_spending", "has_seqsample", "has_adaptive",
    "has_survival_plan", "has_nonph", "has_means_plan", "has_simulation_plot",
    "has_comparison", "has_scenario_heatmap", "has_scenario_power")) {
    outputOptions(output, id, suspendWhenHidden = FALSE)
  }

  output$dashboard_projects <- renderUI({
    snapshots <- c(reactiveValuesToList(planning), reactiveValuesToList(results))
    projects <- unique(Filter(Negate(is.null),
      c(list(current_project()), lapply(snapshots, function(x) x$project))))
    if (!length(projects)) {
      return(div(class = "otd-empty",
        decorative_icon("folder-open"),
        div(strong(tr("No projects in this session", "Nenhum projeto nesta sessão")),
          p(tr("Open a project file or calculate a result to see it here.", "Abra um projeto ou faça um cálculo para vê-lo aqui."))),
        workspace_link("Projects and exports", tr("Open project", "Abrir projeto"), glyph = "arrow-up-from-bracket")))
    }
    div(class = "otd-table-wrap", tabindex = "0", role = "region", `aria-label` = "Session projects",
      tags$table(class = "table", `aria-label` = "Session projects",
        tags$thead(tags$tr(tags$th(scope = "col", tr("Project", "Projeto")), tags$th(scope = "col", tr("Source", "Origem")))),
        tags$tbody(lapply(projects, function(project) {
          tags$tr(tags$th(scope = "row", project$title),
            tags$td(span(class = "otd-project-tag",
              if (identical(project, current_project())) tr("Opened", "Aberto") else tr("Calculated", "Calculado"))))
        }))))
  })

  output$binary_guidance<-renderUI({
    if(value(input$endpoint,"normal")!="binary"||!value(input$workspace,"Design configuration")%in%c("Dashboard","Design configuration","Sample size and power","Monte Carlo simulation","Scenario comparison"))return(NULL)
    tryCatch({
      spec<-do.call(trial_spec,fixed_parameters());n<-value(input$n,64)
      tab <- value(input$workspace, "Design configuration")
      in_batch <- tab == "Scenario comparison" && isTRUE(input$grid_simulate)
      null <- if (in_batch) value(input$grid_null, TRUE) else
        if (tab == "Monte Carlo simulation") value(input$null, TRUE) else FALSE
      d <- binary_diagnostics(spec, n, null)
      if (in_batch && !null) {
        counts <- lapply(grid_projects(), function(project) {
          pars <- project$parameters[names(fixed_parameters())]
          binary_diagnostics(do.call(trial_spec, pars), project$parameters$n_per_arm, FALSE)
        })
        minimum <- vapply(counts, function(item) item$minimum_expected_count, numeric(1))
        d <- counts[[which.min(minimum)]]
        d$scenario <- "least populated batch scenario"
      }
      div(class="otd-note",id="binary-approximation-guidance",role=if(d$sparse)"alert" else "note",
        h4(if(d$sparse)loc("Sparse binary counts: review the analysis") else loc("Binary approximation guidance")),
        p(sprintf(switch(language(),
          "pt-BR" = "Com %s por braço, a menor contagem esperada no cenário de %s é %s.",
          es = "Con %s por brazo, el recuento mínimo esperado en el escenario de %s es %s.",
          "At %s per arm, minimum expected count in the %s is %s"),
          n, loc(d$scenario), signif(d$minimum_expected_count,4))),
        p(loc(d$status)),p(loc("The threshold of five is only a screening heuristic. More simulations improve precision; they do not repair miscalibration.")),
        p(if (in_batch) loc("The batch uses the uncorrected score test. Review each scenario at its frozen risks and enrollment.")
          else loc("Calculate design uses the score approximation. Use the separate Fisher planner for exact-test sizing.")),
        p(loc("At nominal 5%, exact enumeration of the uncorrected score test gives 5.69% rejection with 50 participants per arm and a 50% common response rate. Adequate expected counts do not guarantee calibration.")),
        downloadButton("binary_calibration",loc("Download historical score calibration examples")))
    },error=function(e)div(role="alert",diagnostic(conditionMessage(e))))
  })
  output$binary_calibration<-downloadHandler(filename=function()"binary-score-calibration-v0.3.0.csv",content=function(file){
    file.copy(system.file("validation/binary-score-calibration.csv",package="OpenTrialDesign"),file)
  })
  output$scientific_review<-renderUI({
    tryCatch({
      tab<-value(input$workspace,"Design configuration")
      project<-switch(tab,
        "Study planner" = live_study(),
        "Advanced analyses" = live_advanced(),
        "Margins and allocation"=mean_plan(),
        "Non-PH survival"=nph_project(),
        "Group sequential designs"=make_project("sequential_design",c(list(engine=value(input$engine,"gsDesign")),seq_parameters()),"Review boundaries"),
        "Adaptive designs"=make_project("adaptive_simulation",list(effect=value(input$effect,.5),sd=value(input$sd,1),
          stage1=value(input$stage1,80),planned_total=value(input$planned,160),min_stage2=value(input$min2,40),max_stage2=value(input$max2,240),
          target_cp=value(input$targetcp,.8),alpha=value(input$gsalpha,.025),power=value(input$power,.8),nsim=value(input$nsim,1000),seed=value(input$seed,2026)),"Review adaptation"),
        "Survival studies"=make_project("survival_simulation",c(survival_parameters(),list(n_per_arm=value(input$n,64),events=if(value(input$events,0)==0)NULL else input$events,
          nsim=value(input$nsim,1000),seed=value(input$seed,2026),null=value(input$survnull,FALSE))),"Review survival simulation"),
        "Monte Carlo simulation"=make_project("fixed_simulation",c(fixed_parameters(),list(n_per_arm=value(input$n,64),nsim=value(input$nsim,1000),seed=value(input$seed,2026),null=value(input$null,TRUE),binary_test=if(value(input$endpoint,"normal")=="binary")value(input$binary_test,"score") else "score")),"Review fixed simulation"),
        "Scenario comparison"=grid_projects()[[1]],
        "Projects and exports"=opened(),
        "Example library"=make_project("example",list(id=value(input$example,"TD-001"),nsim=value(input$nsim,1000),seed=value(input$seed,2026)),"Review example"),
        make_project("fixed_sample_size",sizing_parameters(),"Review fixed planning"))
      if(is.null(project))return(helpText(loc("Open a project to review its saved assumptions.")))
      d<-review_project(project)
      if(tab=="Scenario comparison")d<-rbind(d,data.frame(field=c("Grid effects","Grid target powers","Scenario count"),
        value=c(value(input$grid_effects,"0.3,0.5"),value(input$grid_powers,"0.8,0.9"),as.character(length(grid_projects())))))
      review_tab <- if (tab == "Sample size and power") "Design configuration" else tab
      extras<-switch(review_tab,
        "Group sequential designs"=if(value(input$endpoint,"normal")=="normal")list(make_project("sequential_means",c(list(effect=value(input$effect,.5),sd=value(input$sd,1)),seq_parameters()),"Integer enrollment")) else list(),
        "Survival studies"=list(make_project("survival_design",c(survival_parameters(),list(power=value(input$power,.8))),"Survival planning")),
        "Design configuration"=list(make_project("fixed_power",c(fixed_parameters(),list(n_per_arm=value(input$n,64))),"Power at selected enrollment")),list())
      review_value <- function(x) {
        if (language() == "en") return(x)
        if (x %in% names(translation_catalog)) return(loc(x))
        if (tab == "Example library" && startsWith(x, paste0(project$parameters$id, "; "))) {
          row <- local_examples()[catalog$id == project$parameters$id, ]
          return(paste(row$id, row$title, row$assumptions, row$status))
        }
        # Match original phrases in one pass. Never retranslate a replacement.
        matches <- gregexpr(review_pattern, x, perl = TRUE)
        fragments <- regmatches(x, matches)[[1]]
        if (length(fragments)) regmatches(x, matches) <- list(loc(fragments))
        x
      }
      review_field <- function(field) {
        key <- gsub(" ", "_", field, fixed = TRUE)
        if (tab == "Advanced analyses" && key %in% names(advanced_fields))
          return(loc(advanced_fields[[key]]))
        loc(field)
      }
      review_table<-function(rows)tags$table(class="table",tags$tbody(lapply(seq_len(nrow(rows)),function(i)tags$tr(tags$th(scope="row",review_field(rows$field[i])),tags$td(review_value(rows$value[i]))))))
      tagList(
        tags$table(class="table",tags$caption(loc("Live specification; calculated results keep their own frozen settings")),
          tags$tbody(lapply(seq_len(nrow(d)),function(i)tags$tr(tags$th(scope="row",review_field(d$field[i])),tags$td(review_value(d$value[i])))))),
        lapply(extras,function(extra)tags$details(tags$summary(loc(extra$title)),review_table(review_project(extra)))))
    }, error = function(e) {
      p(class = "otd-review-error", role = "alert", diagnostic(conditionMessage(e)))
    })
  })
  outputOptions(output, "scientific_review", suspendWhenHidden = FALSE)
  output$specification<-renderPrint(print_technical(specification()))
  output$fixed_table<-renderTable({req(fixed());result_table(fixed())})
  output$fixed<-renderPrint({
    plan <- planning$fixed
    if (!is.null(plan)) print_technical(plan)
    if (!is.null(planning_errors$fixed)) cat(diagnostic(planning_errors$fixed), "\n")
    if (!is.null(planning_errors$power)) cat(diagnostic(planning_errors$power), "\n")
    else if (!is.null(planning$power)) print_technical(planning$power)
  })
  output$sequential_result<-renderPrint(print_technical(seq()))
  output$sequential_plot<-renderPlot({
    req(planning$seq)
    plot_design(planning$seq) + ggplot2::scale_colour_discrete(labels = loc) +
      ggplot2::labs(x = loc("Information fraction"), y = loc("Canonical Z boundary"),
        colour = loc("Stopping rule")) + analysis_theme()
  }, alt = function() loc("Engine-reported efficacy and any configured futility boundaries at each information fraction."))
  output$seqsample_table<-renderTable({req(seqsample());result_table(seqsample())});output$seqsample_result<-renderPrint(print_technical(seqsample()))
  output$adaptive_result<-renderPrint(print_technical(adaptive()))
  output$survival_result<-renderPrint(print_technical(surv()))
  output$survsim_result<-renderPrint(print_technical(survsim()))
  output$simulation_result<-renderPrint(print_technical(sim()))
  output$simulation_plot<-renderPlot({
    req(sim())
    plot_design(sim()) + ggplot2::labs(y = loc("Rejection probability (exact 95% Monte Carlo interval)")) + analysis_theme()
  }, alt = function() loc("Observed rejection probability with its exact 95 percent Monte Carlo interval."))
  output$comparison<-renderTable(display_table(comparison()));output$example_result<-renderPrint(print_technical(example()))
  output$example_assumptions<-renderPrint({print(local_examples()[catalog$id==input$example,])})
  output$job_status <- renderText(job_label(job_message()))
  output$job_status_icon <- renderUI({
    message <- job_message()
    state <- tolower(sub("[: ].*$", "", message))
    glyph <- switch(state, completed = "check", running = "play", failed = "xmark",
      cancelled = "stop", cancellation = "triangle-exclamation", "minus")
    span(class = paste("otd-status-icon", paste0("is-", state)), decorative_icon(glyph))
  })
  output$capabilities<-renderTable(display_table(runtime_diagnostics()))
  output$snapshot<-renderPrint({x<-selected();req(x);print_technical(if(!is.null(x$project))x$project else x$specification)})
  output$project_execute<-renderUI({
    if (!is.null(import_error())) return(calculation_issue(import_error(), "Project could not be opened"))
    if (is.null(opened())) return(helpText(loc("Open a valid project to enable execution.")))
    actionButton("runproject", loc("Execute opened project"), class = "btn-primary")
  })
  output$import_preview<-renderPrint({if(!is.null(import_error()))cat(diagnostic(import_error())) else {print_technical(opened())}})
  output$downloads<-renderUI({x<-selected();if(is.null(x))return(empty_result(loc("No result selected"), loc("Calculate or execute a project and select its result to export.")));tagList(
    p(class = "otd-field-help", paste("Frozen export source —", x$project$title, "·", x$provenance$method)),
    if(!is.null(x$project))downloadButton("project",tr("Save project JSON", "Salvar projeto JSON")),
    if(!is.null(x$project))downloadButton("r_script",tr("Export R script", "Exportar script R")),
    downloadButton("csv",tr("Export CSV", "Exportar CSV")),downloadButton("bundle",tr("Download reproducibility bundle", "Baixar pacote de reprodução")))})
  output$report_help<-renderText({caps<-runtime_diagnostics();format<-value(input$report_format,"html")
    if(!caps$usable[caps$capability=="Pandoc"])loc("Install Pandoc to render reports.")
    else if(format=="pdf"&&!caps$usable[caps$capability=="LaTeX"])loc("PDF is unavailable: install a LaTeX engine or choose HTML.")
    else if (is.null(selected())) loc("Choose a calculated result in Projects and exports to generate a report.")
    else ""})
  output$report_download<-renderUI({x<-selected();req(x);caps<-runtime_diagnostics();format<-value(input$report_format,"html")
    if(!caps$usable[caps$capability=="Pandoc"]||(format=="pdf"&&!caps$usable[caps$capability=="LaTeX"]))return(NULL)
    downloadButton("report",translated("Download methodological report", language()))})
  output$r_script <- downloadHandler(filename = function() "OpenTrialDesign-replay.R",
    content = function(file) export_script(req(selected()), file))
  output$project<-downloadHandler(filename=function()"OpenTrialDesign-project.json",content=function(file){req(selected()$project);write_project(selected()$project,file)})
  output$csv<-downloadHandler(filename=function()"OpenTrialDesign-results.csv",content=function(file)utils::write.csv(result_table(selected()),file,row.names=FALSE))
  output$bundle<-downloadHandler(filename=function()"OpenTrialDesign-bundle.zip",content=function(file)export_bundle(selected(),file,include_report=FALSE))
  output$report<-downloadHandler(filename=function()paste0("OpenTrialDesign-report.",value(input$report_format,"html")),content=function(file)render_report(selected(),file,value(input$report_format,"html"),language()))
  output$guide<-downloadHandler(filename=function()"OpenTrialDesign-user-guide.html",content=function(file){
    guide<-system.file("doc/user-guide.html",package="OpenTrialDesign")
    if(!nzchar(guide))stop(loc("Install the built source package to include the rendered user guide."))
    file.copy(guide,file)
  })
}
shinyApp(ui,server)
