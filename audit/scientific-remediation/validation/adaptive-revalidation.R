library(OpenTrialDesign)
out <- commandArgs(TRUE)[1]
# Integrate the stage-one Gaussian density. Conditional stage-two power uses
# the *true* contrast for this operating-characteristic calculation. The
# resizing rule itself uses the observed first-stage contrast.
independent <- function(n1, planned, minimum, maximum, cp, critical, sd, delta) {
  w1 <- sqrt(n1 / planned)
  w2 <- sqrt(1 - n1 / planned)
  mu1 <- delta * sqrt(n1) / (2 * sd)
  size <- function(z) {
    observed <- 2 * sd * z / sqrt(n1)
    threshold <- (critical[2] - w1 * z) / w2
    n <- (pmax(0, threshold + qnorm(cp)) / pmax(1e-12, observed / (2 * sd)))^2
    pmin(maximum, pmax(minimum, 2 * ceiling(n / 2)))
  }
  # The decision function is monotone across cutoffs for each feasible even
  # size. Integrate exactly within each interval with constant stage-two n.
  k <- seq(minimum, maximum, by=2)
  boundary <- function(n) (critical[2]/w2+qnorm(cp)) /
    (w1/w2+sqrt(n/n1))
  z <- sort(unique(c(-Inf, pmin(critical[1], boundary(k[-length(k)])), critical[1])))
  intervals <- cbind(head(z,-1),tail(z,-1))
  mid <- rowMeans(intervals)
  m <- size(ifelse(is.finite(mid),mid,intervals[,2]-1))
  sm <- pnorm(intervals[,2],mu1)-pnorm(intervals[,1],mu1)
  first <- pnorm(critical[1],mu1,lower.tail=FALSE)
  reject <- vapply(seq_len(nrow(intervals)),function(i)
    integrate(function(z1) dnorm(z1,mu1)*pnorm((critical[2]-w1*z1)/w2,
      delta*sqrt(m[i])/(2*sd),lower.tail=FALSE),
      intervals[i,1],intervals[i,2],abs.tol=1e-10)$value,numeric(1))
  c(rejection=first+sum(reject), expected_n=n1+sum(sm*m),
    adaptation_rate=sum(sm[m!=planned-n1]), continuation=sum(sm))
}
m <- 25000
rows <- list()
comparisons <- list()
for (fixture in c("default","fixed_stage_two","short_cap")) {
  lower <- if(fixture=="fixed_stage_two") 80 else 40
  upper <- switch(fixture, default=240, fixed_stage_two=80, short_cap=120)
  settings <- list(nsim=m,seed=818,min_stage2=lower,max_stage2=upper)
  after <- do.call(adaptive_simulation,settings)
  before <- do.call(adaptive_simulation,c(settings,list(enrollment_rule="legacy_continuous")))
  native <- rpact::getData(after$data$native)
  n <- native$numberOfCumulatedSubjects[native$trialStop]
  stopifnot(all(n%%2==0),all(n==80 | n>=80+lower),all(n<=80+upper))
  legacy <- rpact::getData(before$data$native)
  comparisons[[fixture]] <- cbind(fixture,after$data$summary,
    legacy_rejection=before$data$summary$estimate,
    legacy_expected_n=before$data$summary$expected_n,
    legacy_maximum_n=before$data$summary$maximum_realized_n,
    legacy_unbalanced=sum(legacy$numberOfCumulatedSubjects[legacy$trialStop]%%2!=0))
  for (j in 1:2) {
    x <- after$data$summary[j,]
    ex <- independent(80,160,lower,upper,.8,after$data$design$criticalValues,1,x$effect)
    estimate <- c(x$estimate,x$expected_n,x$adaptation_rate,x$stage_two_continued/m)
    tol <- c(4*sqrt(ex[1]*(1-ex[1])/m),4*x$expected_n_mcse,
      4*sqrt(ex[3]*(1-ex[3])/m),4*sqrt(ex[4]*(1-ex[4])/m))
    difference <- abs(estimate-ex)
    rows[[length(rows)+1L]] <- data.frame(fixture,scenario=x$scenario, metric=names(ex),
      expected=unname(ex),observed=estimate,absolute_difference=unname(difference),
      tolerance=unname(tol),status=ifelse(difference<=tol+1e-10,"PASS","FAIL"))
  }
}
write.csv(do.call(rbind,comparisons),paste0(out,"-comparison.csv"),row.names=FALSE)
summary <- do.call(rbind,rows)
write.csv(summary,paste0(out,"-reference.csv"),row.names=FALSE)
print(table(summary$status))
stopifnot(all(summary$status=="PASS"))
