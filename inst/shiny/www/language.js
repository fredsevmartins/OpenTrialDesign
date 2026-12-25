// Translate static labels only. Project values, input values, and Shiny's
// internal tab identifiers are independent of the display language.
(() => {
  const pt = new Map(Object.entries({
    "Clinical trial design & simulation":"Desenho e simulação de ensaios clínicos",
    "Skip to main content":"Ir para o conteúdo principal",
    "Toggle navigation":"Alternar navegação", "Close navigation":"Fechar navegação",
    "Workspace navigation":"Navegação", "Clinical trial workflows":"Fluxos de ensaios clínicos",
    "Modules":"Módulos", "Overview":"Visão geral", "Dashboard":"Painel",
    "Study design":"Desenho do estudo", "Study planner":"Planejador de estudos",
    "Design configuration":"Configuração do estudo", "Sample size and power":"Tamanho amostral e poder",
    "Group sequential designs":"Desenhos sequenciais em grupos","Adaptive designs":"Desenhos adaptativos",
    "Advanced methods":"Métodos avançados", "Survival studies":"Estudos de sobrevida",
    "Non-PH survival":"Riscos não proporcionais", "Margins and allocation":"Margens e alocação",
    "Simulation & analysis":"Simulação e análise", "Monte Carlo simulation":"Simulação de Monte Carlo",
    "Scenario comparison":"Comparação de cenários", "Project management":"Gestão de projetos",
    "Projects and exports":"Projetos e exportações", "Scientific reporting":"Relatórios científicos",
    "Resources":"Recursos", "Example library":"Biblioteca de exemplos", "User guide":"Guia do usuário",
    "Project":"Projeto", "Simulation":"Simulação", "Design":"Desenho",
    "Review the current study design, analytical planning and simulation activity.":"Revise o desenho atual, o planejamento e as simulações.",
    "Study and simulation settings":"Configurações do estudo e da simulação",
    "Review scientific assumptions":"Revisar premissas científicas", "Scientific review":"Revisão científica",
    "Choose the scope of these checks":"Escolha o escopo das verificações",
    "Design to check":"Estudo para verificar", "Live fixed design":"Desenho fixo atual",
    "Last study plan":"Último plano calculado","Open study planner":"Abrir planejador",
    "Participants per arm":"Participantes por braço","Total sample size":"Tamanho amostral total",
    "Target power":"Poder-alvo", "Achieved power":"Poder alcançado",
    "Study design summary":"Resumo do desenho", "Live fixed-design assumptions":"Premissas atuais do desenho fixo",
    "Modify design":"Modificar desenho","Review assumptions":"Revisar premissas",
    "Power curve":"Curva de poder","Analytical power":"Poder analítico","Minimum enrollment":"Amostra mínima",
    "Analytical power by total enrollment under the live assumptions":"Poder analítico por tamanho amostral total com as premissas atuais",
    "Session projects":"Projetos da sessão","Opened projects and calculated results":"Projetos abertos e resultados calculados",
    "View projects":"Ver projetos","Workspace activity":"Atividade da sessão",
    "Current project, design and simulation":"Projeto, desenho e simulação atuais",
    "Review fixed planning":"Revisar planejamento fixo","Calculate design":"Calcular desenho",
    "Run simulation":"Executar simulação","Estimate power or type I error":"Estimar poder ou erro tipo I",
    "Generate report":"Gerar relatório","Document a calculated result":"Documentar um resultado",
    "Connect statistical design, recruitment and costs.":"Integre desenho estatístico, recrutamento e custos.",
    "Planning assumptions":"Premissas do planejamento","Study estimates":"Estimativas do estudo",
    "Study method":"Método do estudo","Method":"Método",
    "Baseline adjustment (ANCOVA)":"Ajuste basal (ANCOVA)", "Binary noninferiority":"Não inferioridade binária",
    "Cluster randomization":"Randomização por grupos", "Recruitment only":"Apenas recrutamento",
    "Participants to randomize":"Participantes a randomizar","Mean difference":"Diferença de médias",
    "Marginal SD":"DP marginal","Baseline R²":"R² basal","Baseline coefficients":"Coeficientes basais",
    "People per cluster":"Pessoas por grupo", "Intracluster correlation":"Correlação intraclasse",
    "Control response":"Resposta no controle","Treatment response":"Resposta no tratamento",
    "Absolute loss margin":"Margem de perda absoluta","One-sided alpha":"Alfa unilateral","Two-sided alpha":"Alfa bilateral",
    "Include recruitment and costs":"Incluir recrutamento e custos",
    "Recruitment timeline":"Cronograma de recrutamento","Recruiting sites":"Centros de recrutamento",
    "Screens per site per month":"Triagens por centro por mês","Screen failure fraction":"Fração excluída na triagem",
    "Startup months":"Meses de preparação","Follow-up months":"Meses de acompanhamento",
    "Unit costs":"Custos unitários","Currency":"Moeda","Per site":"Por centro","Per screen":"Por triagem",
    "Per participant":"Por participante","Illustrative values. Enter your own estimates.":"Valores ilustrativos. Insira suas estimativas.",
    "Calculate plan":"Calcular plano","Calculated result":"Resultado calculado","Select result":"Selecionar resultado",
    "Endpoint and hypothesis":"Desfecho e hipótese","Endpoint":"Desfecho","Normal mean":"Média normal",
    "Binary response":"Resposta binária","Alternative hypothesis":"Hipótese alternativa","Two-sided":"Bilateral",
    "Treatment greater":"Tratamento maior","Treatment less":"Tratamento menor","Treatment effect and variability":"Efeito e variabilidade",
    "Treatment minus control effect":"Efeito do tratamento menos controle","Common standard deviation":"Desvio padrão comum",
    "Control response probability":"Probabilidade de resposta no controle","Statistical significance and target power":"Significância e poder-alvo",
    "Total fixed-design alpha":"Alfa total do desenho fixo","Enrollment configuration":"Configuração da amostra",
    "Participants per arm for power evaluation":"Participantes por braço para avaliar o poder",
    "Expected losses per arm (%) for sizing":"Perdas esperadas por braço (%)",
    "Simulation settings":"Configuração da simulação", "Random seed":"Semente aleatória",
    "Study parameters":"Parâmetros do estudo","Scientific results":"Resultados científicos","Technical details":"Detalhes técnicos",
    "Exact binary methods":"Métodos binários exatos","Compare tests at configured enrollment":"Comparar testes na amostra indicada",
    "Fisher search limit per arm":"Limite de busca de Fisher por braço","Plan with Fisher’s exact test":"Planejar com o teste exato de Fisher",
    "Fixed sample size":"Amostra fixa","Fixed power":"Poder fixo","Binary calibration":"Calibração binária","Fisher sample size":"Amostra para Fisher"
  }));
  const picker = document.getElementById("language");
  const root = document.getElementById("otd-shell");
  const updates = [];
  const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  while (walker.nextNode()) {
    const node = walker.currentNode;
    const en = node.data;
    const key = en.trim();
    if (!pt.has(key) || node.parentElement.closest("pre,script,style,textarea")) continue;
    updates.push(br => { node.data = br ? en.replace(key, pt.get(key)) : en; });
  }
  for (const item of root.querySelectorAll("[aria-label],[title]")) {
    for (const attr of ["aria-label", "title"]) {
      const en = item.getAttribute(attr);
      if (pt.has(en)) updates.push(br => item.setAttribute(attr, br ? pt.get(en) : en));
    }
  }
  function update() {
    const br = picker.value === "pt-BR";
    document.documentElement.lang = picker.value;
    for (const apply of updates) apply(br);
  }
  picker.addEventListener("change", update);
  update();
})();
