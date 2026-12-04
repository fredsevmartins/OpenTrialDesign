library(OpenTrialDesign)
out <- commandArgs(TRUE)[1]
results <- list()
record <- function(id, method, input, ref, expected, observed, tolerance, why, level = "Numerical", status = NULL) {
  dif <- if (is.numeric(expected) && is.numeric(observed)) abs(expected - observed) else NA_real_
  if (is.null(status)) status <- if (is.numeric(expected)) {
    if (is.finite(dif) && dif <= tolerance) "PASS" else "FAIL"
  } else if (identical(expected, observed)) "PASS" else "FAIL"
  results[[length(results) + 1L]] <<- data.frame(id, method, input, reference = ref, expected = as.character(expected),
    observed = as.character(observed), absolute_difference = dif,
    relative_difference = if (is.finite(dif) && expected != 0) dif / abs(expected) else NA_real_,
    tolerance, justification = why, evidence_level = level, status)
  write.csv(do.call(rbind, results), out, row.names = FALSE, na = "")
}
nct <- function(nc, nt, shift, sd, alpha, sides = 1) {
  df <- nc + nt - 2
  ncparam <- shift / (sd * sqrt(1 / nc + 1 / nt))
  q <- qt(1-alpha/sides, df)
  suppressWarnings(pt(q, df, ncparam, lower.tail = FALSE) +
    if (sides == 2) pt(-q, df, ncparam) else 0)
}
first_integer <- function(fun, target) {
  lo <- hi <- 2
  while (fun(hi) < target) hi <- hi * 2
  while (lo < hi) {
    mid <- floor((lo + hi) / 2)
    if (fun(mid) >= target) hi <- mid else lo <- mid + 1
  }
  lo
}
binary_normal <- function(n, p0, p1, alpha, sides) {
  p <- (p0+p1)/2
  s0 <- sqrt(2*p*(1-p)/n)
  s1 <- sqrt((p0*(1-p0)+p1*(1-p1))/n)
  critical <- qnorm(1-alpha/sides)*s0
  pnorm((abs(p1-p0)-critical)/s1) +
    if (sides == 2) pnorm((-abs(p1-p0)-critical)/s1) else 0
}
test_binary <- function(n, p0, p1, alpha, alternative = "two.sided", fisher = FALSE) {
  tab <- expand.grid(t = 0:n, c = 0:n)
  diff <- (tab$t-tab$c)/n
  pooled <- (tab$t+tab$c)/(2*n)
  z <- ifelse(pooled == 0 | pooled == 1, 0, diff/sqrt(2*pooled*(1-pooled)/n))
  p <- switch(alternative, two.sided = 2*pnorm(-abs(z)), less = pnorm(z), greater = pnorm(-z))
  if (fisher) {
    stopifnot(alternative == "greater")
    p <- phyper(tab$t-1, tab$t+tab$c, 2*n-tab$t-tab$c, n, lower.tail = FALSE)
  }
  sum(dbinom(tab$t, n, p1)*dbinom(tab$c, n, p0)*(p <= alpha))
}
enforce <- function(label, expr) {
  got <- tryCatch({force(expr); "accepted"}, error = function(e) "rejected")
  record(label, "Domain", label, "Declared domain", "rejected", got, NA, "Invalid configuration must stop")
}
for (k in seq_along(c(.5, -.5, .005, 2, 1e6))) {
  effect <- c(.5, -.5, .005, 2, 1e6)[k]
  alpha <- c(.05, .025, .05, 1e-12, .05)[k]
  target <- c(.8, .9, .8, .999, .8)[k]
  sided <- if (effect < 0) 1 else 2
  a <- if (sided == 2) "two.sided" else "less"
  fun <- function(n) nct(n,n,abs(effect),1,alpha,sided)
  # For the saturation fixture, both tails are separated by >100,000 SE.
  ex <- if (effect == 1e6) 2 else first_integer(fun, target)
  actual <- sample_size(trial_spec(effect=effect, alpha=alpha, power=target, alternative=a))$data
  input <- sprintf("effect=%s alpha=%s target=%s alternative=%s", effect,alpha,target,a)
  record(paste0("N",k,"a"),"Normal sizing",input,"noncentral-t tail equations and integer bisection",ex,actual$n_per_arm,0,"Minimum integer per arm")
  record(paste0("N",k,"b"),"Normal power",input,"direct noncentral-t quantiles and CDF",if (effect == 1e6) 1 else fun(ex),actual$achieved_power,1e-7,"Distribution-evaluation tolerance")
}
for (k in 1:3) {
  p0 <- c(.3,.5,1e-6)[k]; p1 <- c(.45,.35,.001001)[k]
  s <- if (k == 2) 1 else 2; a <- if (s == 1) "less" else "two.sided"
  alpha <- if (s == 1) .025 else .05
  fun <- function(n) binary_normal(n,p0,p1,alpha,s)
  n <- first_integer(fun,.8)
  actual <- sample_size(trial_spec("binary",effect=p1-p0,p_control=p0,alpha=alpha,alternative=a))$data
  record(paste0("B",k),"Binary asymptotic sizing",sprintf("pC=%s pT=%s sides=%s",p0,p1,s),
    "Two-normal pooled-null/unpooled-alternative approximation",n,actual$n_per_arm,0,"Compare integer threshold, separate from actual test calibration")
}
for (k in 1:3) {
  n <- c(10,30,50)[k]; p0 <- c(.01,.25,.5)[k]
  exact <- test_binary(n,p0,p0,.05)
  record(paste0("BC",k),"Score null calibration",sprintf("n=%s each pC=pT=%s",n,p0),
    "Exact joint binomial enumeration of pooled score rule",.05,exact,.005,
    "Audit screening threshold of 0.005 absolute; failure is a design calibration discrepancy, not an implementation mismatch","Method calibration")
}
p0 <- .1; p1 <- .25; n <- 25; nsim <- 12000
spec <- trial_spec("binary",effect=p1-p0,p_control=p0,alternative="greater")
for (method in c("score","fisher")) {
  ex <- test_binary(n,p0,p1,.05,"greater",method=="fisher")
  sim <- simulate_trial(spec,n,nsim=nsim,seed=9103,null=FALSE,binary_test=method)$data
  record(paste0("BM-",method),"Binary empirical power","n=25 pC=.10 pT=.25 greater alpha=.05",
    "Exact binomial enumeration with independent rejection rule",ex,sim$estimate,
    4*sqrt(ex*(1-ex)/nsim),"Four reference Monte Carlo SEs; independent seeds unnecessary for exact reference")
}
enforce("zero effect",trial_spec(effect=0))
enforce("sign mismatch",trial_spec(effect=-.2,alternative="greater"))
enforce("impossible binary probability",trial_spec("binary",effect=.3,p_control=.9))
enforce("above supported integer ceiling",sample_size(trial_spec(effect=1e-5)))
enforce("duplicate information",sequential_design(information=c(.5,.5,1)))
enforce("invalid final information",sequential_design(information=c(.5,.9)))
enforce("adaptive odd first-stage enrollment",adaptive_simulation(stage1=79,nsim=2))
enforce("survival event count exceeds enrollment",simulate_survival(10,events=21,nsim=2))
enforce("non-PH incompatible allocation",simulate_nonph(n_total=101,allocation_control=2,nsim=2))
enforce("NI effect exactly on sizing margin",means_design("noninferiority",effect=-.3))
enforce("equivalence crossed bounds",means_design("equivalence",lower=.3,upper=-.3))

# Independent bivariate Gaussian quadrature, with lower stopping if enforced.
cross <- function(upper, lower, rho, mu = c(0,0)) {
  pnorm(upper[1],mu[1],lower.tail=FALSE) +
    integrate(function(z) dnorm(z,mu[1])*pnorm(upper[2],mu[2]+rho*(z-mu[1]),sqrt(1-rho^2),lower.tail=FALSE),
      lower,upper[1],abs.tol=1e-11)$value
}
for (engine in c("gsDesign","rpact")) for (rule in c("none","binding","nonbinding")) {
  x <- sequential_design(engine,futility=rule)
  b <- x$data$boundaries; rho <- sqrt(b$information[1])
  null <- cross(b$efficacy, if (rule=="binding") b$futility[1] else -Inf, rho)
  record(paste("GS",engine,rule,sep="-"),"Two-look canonical alpha",paste(engine,rule,"OF info=.5,1"),
    "Independent conditional bivariate normal quadrature",.025,null,5e-5,
    "Numerical spending tolerance; ignore lower stopping for nonbinding alpha protection")
}
for (engine in c("gsDesign","rpact")) {
  x <- sequential_design(engine,information=seq(.1,1,.1),spending="Pocock")
  record(paste0("GS10-",engine),"Ten-look stress","10 looks; Pocock; no futility",
    "Boundary sanity and complete design dimensions",10,sum(is.finite(x$data$boundaries$efficacy)),0,"Structural check","Wrapper")
}
integer <- sequential_sample_size()
record("GSI","Integer sequential enrollment","defaults, rpact",
  "Integer stage ratios equal returned realized information",1,
  as.numeric(all.equal(integer$data$stage_plan$n_per_arm/integer$data$n_per_arm,
    integer$data$stage_plan$information,tolerance=1e-14)==TRUE),0,"Bookkeeping check; independent power under exact small-n law not asserted","Wrapper")
x <- sequential_design()
b <- x$data$boundaries
expected <- cross(b$efficacy,-Inf,sqrt(.5))
record("GSMC","Canonical sequential simulation","defaults; theta=0; 25000", "Bivariate Gaussian quadrature",expected,
  simulate_sequential(x,nsim=25000,seed=81)$data$estimate,4*sqrt(expected*(1-expected)/25000),"Four reference Monte Carlo SEs")

# Fixed stage size isolates the inverse-normal combination and efficacy decisions.
m <- 14000
ad <- adaptive_simulation(min_stage2=80,max_stage2=80,nsim=m,seed=112)
u <- ad$data$design$criticalValues
for (j in 1:2) {
  effect <- c(0,.5)[j]
  ex <- cross(u,-Inf,sqrt(.5),effect*sqrt(c(80,160))/2)
  record(paste0("AD",j),"Inverse-normal fixed-size special case",sprintf("80+80 effect=%s nsim=%s",effect,m),
    "Bivariate Gaussian quadrature using returned boundaries",ex,ad$data$summary$estimate[j],
    4*sqrt(ex*(1-ex)/m),"Four reference Monte Carlo SEs; this isolates fixed weights")
}
ad <- adaptive_simulation(nsim=25000,seed=818)
record("AD3","Adaptive null under resizing","defaults; 25000", "Conditional independence gives the same canonical null crossing law",
  .025,ad$data$summary$estimate[1],4*sqrt(.025*.975/25000),"Point-null screening in one configured adaptation; no broader error-control claim")
terminal <- rpact::getData(ad$data$native)
terminal <- terminal[terminal$trialStop,]
record("AD4","Adaptive stage bounds","defaults; native terminal data","Stage-one stop at 80; total otherwise 120–320","within bounds",
  if (all(terminal$numberOfCumulatedSubjects==80 | (terminal$numberOfCumulatedSubjects>=120-1e-8 & terminal$numberOfCumulatedSubjects<=320+1e-8))) "within bounds" else "outside bounds",
  NA,"Native realization range check","Wrapper")

# Integrate the pooled variance distribution to get independent exact TOST power.
tost <- function(nc,nt,effect,sd,lower,upper,alpha) {
  df <- nc+nt-2
  se <- sd*sqrt(1/nc+1/nt)
  critic <- qt(1-alpha,df)*se
  vmax <- df*((upper-lower)/(2*critic))^2
  integrate(function(v) {
    s <- sqrt(v/df)
    (pnorm((upper-critic*s-effect)/se)-pnorm((lower+critic*s-effect)/se))*dchisq(v,df)
  },0,vmax,abs.tol=1e-11, subdivisions=1000)$value
}
for (ratio in c(1,2,4)) {
  nc <- 42; nt <- nc*ratio
  ex <- tost(nc,nt,.04,1,-.3,.3,.05)
  observed <- means_design("equivalence",effect=.04,alpha=.05,lower=-.3,upper=.3,n_control=nc,n_treatment=nt)$data$achieved_power
  record(paste0("TOST",ratio),"Unequal allocation TOST",sprintf("nC=42 nT=%s limits=(-.3,.3) effect=.04",nt),
    "Independent integration over pooled chi-square variance",ex,observed,2e-6,"Exact Owen-Q versus numerical integration")
}
for (a in c("greater","less")) {
  effect <- if (a=="greater") .1 else -.1
  x <- means_design(effect=effect,alternative=a,n_control=40,n_treatment=80)
  ex <- nct(40,80,.4,1,.025)
  record(paste0("NI-",a),"Unequal allocation NI",paste(a,"nC=40 nT=80 margin=.3"),
    "Pooled noncentral t under shifted NI boundary",ex,x$data$achieved_power,5e-4,"Screen rpact t approximation against exact pooled t power")
}
nm <- simulate_means_design(n_control=80,n_treatment=120,hypothesis="equivalence",effect=0,alpha=.05,nsim=10000,seed=231)
for (j in 1:3) {
  ex <- tost(80,120,c(-.3,.3,0)[j],1,-.3,.3,.05)
  record(paste0("TM",j),"TOST simulation",paste("scenario",nm$data$summary$scenario[j]),"Exact independent pooled-variance integral",
    ex,nm$data$summary$estimate[j],4*sqrt(ex*(1-ex)/10000),"Four reference Monte Carlo SEs")
}

ph <- survival_design()
ev <- (qnorm(.975)+qnorm(.8))^2/(.25*log(.7)^2)
record("PH1","Schoenfeld events","HR .7 alpha .025 power .8; equal allocation","Closed-form Schoenfeld equation",ev,ph$data$native$eventsFixed,.02,
  "Native continuous requirement, not operational rounding")
prob_event <- function(lambda, dropout_hazard, accrual, followup) {
  g <- lambda+dropout_hazard
  lambda/g*(1-exp(-g*followup)*(-expm1(-g*accrual))/(g*accrual))
}
p_event <- mean(prob_event(log(2)/12*c(1,.7),0,18,12))
record("PH2","Schoenfeld enrollment","default exponential survival; uniform accrual","Closed-form integrated event probability",
  ev/p_event,ph$data$native$nFixed,.05,"Continuous planning target with uniform accrual")
# No-tie, manual logrank using independent event, censoring and recruitment draws.
inverse_event <- function(u, starts, hazard) {
  H <- c(0,cumsum(diff(starts)*head(hazard,-1)))
  j <- findInterval(u,H)
  starts[j]+(u-H[j])/hazard[j]
}
one_logrank <- function(n, arm, starts, h0, h1, entry_width, dropout_hazard, cap, target, alpha) {
  entry <- runif(n,0,entry_width)
  wait <- rexp(n)
  event <- ifelse(arm, inverse_event(wait,starts,h1), inverse_event(wait,starts,h0))
  drop <- if (dropout_hazard==0) rep(Inf,n) else rexp(n,dropout_hazard)
  eligible <- event <= drop & entry+event <= cap
  finish <- if (sum(eligible) >= target) sort((entry+event)[eligible])[target] else cap
  include <- entry < finish
  finish_time <- pmin(event, drop, finish-entry)[include]
  status <- (eligible & entry+event <= finish)[include]
  tr <- arm[include]
  o <- order(finish_time, decreasing=TRUE)
  p <- cumsum(tr[o])/seq_along(o)
  failures <- status[o]
  v <- sum((p*(1-p))[failures]); u <- sum((tr[o]-p)[failures])
  c(reject=as.numeric(v>0 && pnorm(u/sqrt(v))<=alpha), events=sum(failures), time=finish,
    enrollment=sum(include))
}
ns <- 2500
for (stress in c(FALSE,TRUE)) {
  h <- log(2)/12
  dr <- if (stress) .65 else .1
  A <- if (stress) 24 else 12; F <- if (stress) 1 else 12
  HR <- if (stress) .25 else .65
  set.seed(322)
  ref <- replicate(ns,one_logrank(120,rep(c(FALSE,TRUE),each=60),0,h,h*HR,A,-log1p(-dr)/12,A+F,55,.025))
  sim <- simulate_survival(60,hazard_ratio=HR,accrual=A,followup=F,dropout=dr,events=55,nsim=ns,seed=191)$data
  ex <- mean(ref["reject",])
  record(paste0("PHMC",stress),"Survival empirical rejection",sprintf("HR=%s accrual=%s followup=%s dropout=%s",HR,A,F,dr),
    "Independent exponential simulation and manual no-tie logrank",ex,sim$estimate,
    4*sqrt(ex*(1-ex)/ns+sim$mcse^2),"Four pooled Monte Carlo SEs for distinct RNG streams")
  record(paste0("PHEV",stress),"Events under cap",sprintf("HR=%s accrual=%s followup=%s dropout=%s",HR,A,F,dr),
    "Independent exponential simulation and calendar stopping",mean(ref["events",]),sim$mean_events,
    4*sqrt(var(ref["events",])/ns+sim$mean_events_uncertainty[["mcse"]]^2),"Four pooled Monte Carlo SEs")
}
for (crossing in c(FALSE,TRUE)) {
  h0 <- c(.06,.06); h1 <- if (crossing) c(.11,.022) else c(.06,.03)
  fit <- simulate_nonph(lambda_treatment=h1,nsim=3500,seed=388)
  for (j in 1:2) {
    set.seed(808+j)
    h <- if (j==1) h0 else h1
    ref <- replicate(3500,one_logrank(200,rep(c(FALSE,TRUE),each=100),c(0,6),h0,h,12,0,Inf,100,.025))
    ex <- mean(ref["reject",]); obs <- fit$data$summary$estimate[j]
    record(paste0("NPH",crossing,j),"Piecewise logrank",sprintf("crossing=%s scenario=%d",crossing,j),
      "Independent inverse cumulative hazard simulation and manual logrank with random uniform entry",
      ex,obs,4*sqrt(ex*(1-ex)/3500+fit$data$summary$mcse[j]^2),
      "Four pooled SEs; native and reference accrual/assignment mechanisms may differ","Independent model comparison",
      if(abs(ex-obs)>4*sqrt(ex*(1-ex)/3500+fit$data$summary$mcse[j]^2)) "INCONCLUSIVE" else "PASS")
  }
}
enforce("non-PH high-dropout missing targets", suppressWarnings(simulate_nonph(n_total=60,events=55,dropout=.95,nsim=20)))
record("U-AD","Adaptive robustness","Non-normal, variance drift, delayed outcomes, and operational deviations","Independent protocol-specific generators",
  "analysis plan and fixtures required","not run",NA,"Outside implemented model","Clinical qualification","NOT EXECUTED")
record("U-LONG","Longitudinal, multiple endpoints and clinical qualification","No implemented model or real qualification protocol",
  "Fit-for-purpose risk and protocol-specific validation","not in scope of executable engine","not run",NA,"No such engine or protocol evidence","Clinical qualification","NOT EXECUTED")

# Independent checks of sequential conditional power and expected information.
seq <- sequential_design()
b <- seq$data$boundaries; ni <- seq$data$native$n.I
expect_i <- ni[1] + (ni[2]-ni[1])*pnorm(b$efficacy[1])
record("GS-EI","Expected canonical information","gsDesign default, equality null",
  "First information plus continuation probability times information increment",expect_i,
  sequential_power(seq,theta=0)$data$expected_information,1e-5,"Independent two-look expectation")
z <- 1.5; theta <- seq$data$native$delta
expected_cp <- pnorm(b$efficacy[2],sqrt(ni[1]/ni[2])*z+theta*(ni[2]-ni[1])/sqrt(ni[2]),
  sqrt(1-ni[1]/ni[2]),lower.tail=FALSE)
record("GS-CP","Conditional power","gsDesign default; z=1.5 at look one",
  "Conditional normal increment given observed interim Z and future design drift",expected_cp,
  sum(conditional_power(seq,z=z)$data$native$upper$prob),1e-5,"Independent two-look probability under fixed future drift")
# Review scope: the same path can be mathematically valid and operationally fractional.
non_integer <- sum(abs(terminal$numberOfCumulatedSubjects/2-round(terminal$numberOfCumulatedSubjects/2))>1e-9)
record("AD-INT","Equal allocation implementability","default resizing; 25000 per scenario",
  "Balanced patient totals must be even integers",0,non_integer,0,"Operational portability criterion; native fractional information model permits this","Operational scope")
rr <- means_design("superiority",effect=1.5,allocation_ratio=.35)
enough <- nct(15,6,1.5,1,.025)
record("NI-INT","Allocation integer search efficiency","superiority effect=1.5 ratio=.35, default target .8",
  "Feasible 15 control + 6 treatment; exact pooled power meets target",21,rr$data$n_total,0,
  paste("Audit checks minimal feasible enrollment along ceil(.35 nC). At 21 power is",signif(enough,7)),"Planning efficiency")
ex <- nct(64,64,.5,1,.05,2)
x <- simulate_trial(trial_spec(),64,nsim=9000,seed=182)
record("NMC-A","Normal simulation","n=64 per arm effect=.5 two-sided alpha .05",
  "Exact independent pooled noncentral t equation",ex,x$data$estimate,4*sqrt(ex*(1-ex)/9000),
  "Four reference Monte Carlo SEs")
x0 <- simulate_trial(trial_spec(),64,nsim=9000,seed=183,null=TRUE)
record("NMC-0","Normal simulation equality null","n=64 per arm alpha .05, null",
  "Exact null t distribution",.05,x0$data$estimate,4*sqrt(.05*.95/9000),
  "Four reference Monte Carlo SEs")
k <- x0$data$rejections; m <- x0$data$nsim
record("MC-CI","Monte Carlo binomial lower limit","normal null fixture", "Beta quantile inversion",qbeta(.025,k,m-k+1),
  x0$data$lower,1e-12,"Clopper–Pearson lower limit; independent expression")
record("MC-SEED","Seed determinism","normal null n=64; seed=183", "Independent repeat in pinned R environment",
  x0$data$rejections,simulate_trial(trial_spec(),64,nsim=9000,seed=183,null=TRUE)$data$rejections,0,"Same-build replay","Reproducibility")

# Mirror the near-zero binary risk case toward one.
ex <- binary_normal(8000,.999999,.998999,.05,2)
mirror <- trial_power(trial_spec("binary",effect=-.001,p_control=.999999),8000)$data$power
record("B4","Binary analytical power near one","n=8000, pC=.999999, pT=.998999","Direct two-normal tail approximation",ex,mirror,1e-8,"Agreement under stated approximation, no finite-sample claim")
for (margin in c(.001,5)) {
  actual <- means_design(effect=0,margin=margin,alpha=.025,n_control=30,n_treatment=60)
  record(paste0("NI-M",margin),"Extreme NI margin sensitivity",paste("margin",margin,"nC=30 nT=60; effect=0"),
    "Pooled noncentral t at the shifted null",nct(30,60,margin,1,.025),actual$data$achieved_power,5e-4,
    "Mathematical effectiveness under a specified margin, unrelated to clinical acceptability")
}
h0 <- c(.06,.06); h1 <- c(.03,.06)
diminishing <- simulate_nonph(lambda_treatment=h1,nsim=3500,seed=498)
set.seed(419)
reference <- replicate(3500,one_logrank(200,rep(c(FALSE,TRUE),each=100),c(0,6),h0,h1,12,0,Inf,100,.025))
ex <- mean(reference["reject",])
obs <- diminishing$data$summary$estimate[2]
tol <- 4*sqrt(ex*(1-ex)/3500+diminishing$data$summary$mcse[2]^2)
record("NPH-DIM","Piecewise diminishing treatment effect","treatment hazard .03 then .06, control .06",
  "Independent piecewise exponential generator and manual score",ex,obs,tol,
  "Four pooled SEs; native and reference accrual/assignment mechanisms may differ","Independent model comparison",
  if(abs(ex-obs)>tol) "INCONCLUSIVE" else "PASS")
grid <- scenario_grid(trial_project("fixed_simulation",list(null=TRUE,nsim=500,seed=2026)),
  list(effect=c(.3,.5),power=c(.8,.9)),seed_strategy="preserve")
paired <- run_scenarios(grid)
records <- vapply(paired$data$results,function(x)x$data$estimate,numeric(1))
record("GRID0","Scenario equality-null invariance","identical seed, fixed N, vary effect and target power",
  "Actual generating null effect, test and subject counts are invariant",1,length(unique(records)),0,
  "Same-stream identical equality-null execution across irrelevant axes","Reproducibility")
print(table(vapply(results,function(x)x$status,character(1))))
print(sessionInfo())
