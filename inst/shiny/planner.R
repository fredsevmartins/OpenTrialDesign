# The language switch updates labels without destroying bound input controls.
planner_names <- c("Baseline adjustment (ANCOVA)" = "ancova_design",
  "Binary noninferiority" = "binary_ni_design", "Cluster randomization" = "cluster_design",
  "Recruitment only" = "recruitment_plan")

planner_ui <- function() {
  field <- function(key, label, initial, step = 1, min = 0, max = NA)
    numericInput(paste0("sp_", key), label, initial, min = min, max = max, step = step)
  analysis_page("Study planner", "Connect statistical design, recruitment and costs.", "calendar-days",
    tagList(
      parameter_group("Study method", native_select("sp_method", "Method", planner_names),
        conditionalPanel("input.sp_method === 'recruitment_plan'",
          field("n_total", "Participants to randomize", 128, min = 1)),
        conditionalPanel("input.sp_method === 'ancova_design' || input.sp_method === 'cluster_design'",
          field("effect", "Mean difference", .5, .05, NA), field("sd", "Marginal SD", 1, .1)),
        conditionalPanel("input.sp_method === 'ancova_design'",
          field("r_squared", "Baseline R²", .25, .05, 0, .999),
          field("covariates", "Baseline coefficients", 1)),
        conditionalPanel("input.sp_method === 'cluster_design'",
          field("cluster_size", "People per cluster", 20, min = 2),
          field("icc", "Intracluster correlation", .05, .01, 0, .999)),
        conditionalPanel("input.sp_method === 'binary_ni_design'",
          field("p_control", "Control response", .7, .01, 0, 1),
          field("p_treatment", "Treatment response", .7, .01, 0, 1),
          field("margin", "Absolute loss margin", .1, .01, 0, 1),
          field("ni_alpha", "One-sided alpha", .025, .005, 0, .5)),
        conditionalPanel("input.sp_method === 'ancova_design' || input.sp_method === 'cluster_design'",
          field("alpha", "Two-sided alpha", .05, .005, 0, .5)),
        conditionalPanel("input.sp_method !== 'recruitment_plan'",
          field("power", "Target power", .8, .05, 0, 1),
          checkboxInput("sp_include_operations", "Include recruitment and costs", TRUE))),
      conditionalPanel("input.sp_include_operations || input.sp_method === 'recruitment_plan'",
        parameter_group("Recruitment timeline",
          field("sites", "Recruiting sites", 8, min = 1),
          field("screen_rate", "Screens per site per month", 2, .5),
          field("screen_failure", "Screen failure fraction", 0, .05, 0, .99),
          field("startup_months", "Startup months", 2, .5),
          field("followup_months", "Follow-up months", 6, .5)),
        parameter_group("Unit costs",
          native_select("sp_currency", "Currency", c("BRL", "USD", "EUR")),
          field("cost_site", "Per site", 10000, 100),
          field("cost_screen", "Per screen", 250, 10),
          field("cost_patient", "Per participant", 5000, 100),
          description = "Illustrative values. Enter your own estimates.")),
      actions(actionButton("sp_calculate", "Calculate plan", class = "btn-primary"))),
    tagList(uiOutput("sp_results")), "Planning assumptions", "Study estimates")
}

planner_project <- function(input) {
  method <- input$sp_method
  if (is.null(method)) method <- "ancova_design"
  defaults <- trial_project(method)$parameters
  get_input <- function(key) {
    id <- if (key == "alpha" && method == "binary_ni_design") "ni_alpha" else key
    v <- input[[paste0("sp_", id)]]
    if (!is.null(v)) return(v)
    if (key == "include_operations") TRUE else defaults[[key]]
  }
  args <- lapply(names(defaults), get_input)
  names(args) <- names(defaults)
  if (identical(args$include_operations, FALSE)) {
    # Inactive budget edits must not invalidate a statistical calculation.
    args[setdiff(names(formals(recruitment_plan)), "n_total")] <- NULL
  }
  trial_project(method, args, names(planner_names)[match(method, planner_names)])
}

check_panel <- function(x, pt, es = FALSE) {
  tr <- function(en, br) if (pt) br else if (es) translated(en, "es") else en
  d <- x$data
  s <- x$specification
  workflow <- x$project$workflow
  row <- function(label, ok = NA) {
    state <- if (is.na(ok)) "review" else if (ok) "ok" else "attention"
    div(class = "sp-check", span(label), strong(class = paste0("sp-", state),
      switch(state, review = tr("Review", "Revisar"), ok = tr("Met", "Atendido"),
        attention = tr("Attention", "Atenção"))))
  }
  result_card(tr("Scientific checks", "Verificações científicas"),
    tr("Planning checks only. Independent protocol review is still required.",
       "Verificações de planejamento. O protocolo ainda exige revisão independente."), "clipboard-check",
    if (!is.null(d$achieved_power)) row(tr("Target power", "Poder-alvo"), d$achieved_power >= s$power),
    if (!is.null(d$previous_power) && is.finite(d$previous_power))
      row(tr("One fewer unit per arm falls below target", "Uma unidade a menos por braço fica abaixo da meta"),
          d$previous_power < s$power),
    if (!is.null(d$n_per_arm))
      row(tr("Equal allocation", "Alocação equilibrada"), d$n_per_arm * 2 == d$n_total),
    if (identical(workflow, "binary_ni_design")) tagList(
      row(tr("Expected counts ≥ 5 (screen only)", "Contagens esperadas ≥ 5 (triagem)"), d$minimum_expected_count >= 5),
      row(tr("Clinical basis for the margin and finite-sample error", "Justificativa clínica da margem e erro em amostras finitas"))),
    if (identical(workflow, "ancova_design"))
      row(tr("Baseline balance, R² and common slopes", "Equilíbrio basal, R² e inclinações comuns")),
    if (identical(workflow, "cluster_design"))
      row(tr("Available clusters, equal sizes and ICC", "Disponibilidade de grupos, tamanhos iguais e correlação intraclasse")),
    if (identical(s$endpoint, "binary")) tagList(
      row(tr("Expected counts ≥ 5 (screen only)", "Contagens esperadas ≥ 5 (triagem)"), !x$diagnostics$sparse),
      row(tr("Verify finite-sample type I error", "Verificar erro tipo I em amostras finitas"))),
    if (!is.null(d$screened)) row(tr("Site capacity and unit costs", "Capacidade dos centros e custos unitários")))
}

planner_title <- function(method, pt, es = FALSE) {
  tr <- function(en, br) if (pt) br else if (es) translated(en, "es") else en
  switch(method, ancova_design = "ANCOVA",
    binary_ni_design = tr("Binary noninferiority", "Não inferioridade binária"),
    cluster_design = tr("Cluster randomization", "Randomização por grupos"),
    recruitment_plan = tr("Recruitment only", "Apenas recrutamento"))
}

planner_result <- function(x, changed, pt, es = FALSE) {
  tr <- function(en, br) if (pt) br else if (es) translated(en, "es") else en
  num <- function(x, digits = 0) formatC(x, format = "f", digits = digits,
    big.mark = if (pt || es) "." else ",", decimal.mark = if (pt || es) "," else ".")
  d <- x$data
  p <- x$project$parameters
  method <- x$project$workflow
  money <- function(x) paste(d$currency, num(x, 2))
  title <- planner_title(method, pt, es)
  note <- switch(method,
    ancova_design = tr("Balanced baseline covariates and common slopes. Random imbalance can reduce power.",
      "Covariáveis basais equilibradas e inclinações comuns. Desequilíbrios podem reduzir o poder."),
    binary_ni_design = tr("Higher response is better. The one-sided score approximation uses treatment minus control.",
      "Maior resposta é melhor. A aproximação unilateral de escore usa tratamento menos controle."),
    cluster_design = tr("Two-sided t test of independent cluster means. Recruiting sites may differ from randomized clusters.",
      "Teste t bilateral de médias de grupos independentes. Centros de recrutamento podem diferir dos grupos randomizados."),
    recruitment_plan = tr("Enrollment supplied manually. No power calculation.", "Amostra informada manualmente. Sem cálculo de poder."))
  stage <- function(label, months, color) div(class = "sp-stage",
    div(span(label), strong(paste(num(months, 2), tr("months", "meses")))),
    div(class = "sp-track", div(style = sprintf("background:%s;width:%.3f%%", color, months / d$total_months * 100))))
  cost <- function(label, amount) div(class = "sp-check", span(label), strong(money(amount)))
  tagList(
    div(role = "status", class = if (changed) "otd-calculation-issue" else "otd-note",
      if (changed) tr("Outdated. Recalculate after editing assumptions.", "Desatualizado. Recalcule após alterar as premissas.")
      else tr("Frozen plan. Export it under Projects and exports.", "Plano salvo na sessão. Exporte em Projetos e exportações.")),
    result_card(title, note, "chart-simple",
      div(class = "otd-sample-metrics",
        fixed_kpi(tr("Participants", "Participantes"), num(d$n_total), "users", "blue"),
        if (!is.null(d$n_per_arm)) fixed_kpi(tr("Per arm", "Por braço"), num(d$n_per_arm), "user-group", "teal"),
        if (!is.null(d$achieved_power)) fixed_kpi(tr("Planning power", "Poder estimado"), paste0(num(100*d$achieved_power, 2), "%"), "bullseye", "green"),
        if (!is.null(d$screened)) fixed_kpi(tr("Screened", "Triados"), num(d$screened), "clipboard-check", "violet")),
      if (method == "cluster_design") tags$p(paste(d$clusters_per_arm, tr("clusters per arm. Design effect", "grupos por braço. Efeito do desenho"), num(d$design_effect, 2))),
      if (method == "ancova_design") tags$p(paste(tr("Residual SD", "DP residual"), num(d$residual_sd, 3), "·", d$df, tr("degrees of freedom", "graus de liberdade"))),
      if (method == "binary_ni_design") tags$p(paste("H₀ · pT − pC ≤", num(-p$margin, 3), "·", tr("Smallest expected count", "Menor contagem esperada"), num(d$minimum_expected_count, 1)))),
    if (!is.null(d$total_cost)) tagList(
      result_card(paste(num(d$total_months, 2), tr("months", "meses")),
        tr("Simultaneous activation and constant screening. No losses after randomization.",
           "Ativação simultânea e triagem constante. Sem perdas após a randomização."), "calendar-days",
        stage(tr("Startup", "Preparação"), p$startup_months, "#5678a6"),
        stage(tr("Recruitment", "Recrutamento"), d$recruitment_months, "#008c95"),
        stage(tr("Follow-up", "Acompanhamento"), p$followup_months, "#6f63ac")),
      result_card(money(d$total_cost), tr("Estimated direct costs", "Custos diretos estimados"), "calculator",
        cost(tr("Site activation", "Ativação dos centros"), d$site_cost),
        cost(tr("Screening", "Triagem"), d$screening_cost),
        cost(tr("Participants", "Participantes"), d$participant_cost))),
    check_panel(x, pt, es))
}
