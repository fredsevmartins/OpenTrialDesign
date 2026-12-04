# Independent enumeration for the two existing analysis choices.
library(OpenTrialDesign)
out <- commandArgs(TRUE)[1]
tables <- function(n) {
  t <- rep(0:n, times=n+1)
  c <- rep(0:n, each=n+1)
  m <- t+c
  pooled <- m/(2*n)
  z <- abs(t-c)/sqrt(2*n*pooled*(1-pooled))
  z[m %in% c(0,2*n)] <- 0
  # The equal-arm conditional hypergeometric distribution is symmetric.
  # Its probability-ordered two-sided p-value sums the two extreme tails.
  fisher <- pmin(1,2*phyper(pmin(t,c),m,2*n-m,n))
  list(t=t,c=c,score=2*pnorm(-z),fisher=fisher)
}
risk <- function(n, p0, p1, pvalue, alpha, t, c) {
  sum(dbinom(t,n,p1)*dbinom(c,n,p0)*(pvalue <= alpha*(1+1e-12)))
}
sizes <- c(2,5,10,15,20,30,40,50,64,100,150,200,300)
risks <- c(.001,.005,.01,.025,.05,.1,.2,.3,.4,.5,.6,.7,.8,.9,.95,.975,.99,.995,.999)
alphas <- c(.001,.01,.025,.05,.10)
all <- lapply(sizes, function(n) {
  b <- tables(n)
  grid <- expand.grid(p=risks,alpha=alphas,method=c("score","fisher"),stringsAsFactors=FALSE)
  grid$n_per_arm <- n
  grid$type_I_error <- mapply(function(p,a,m) risk(n,p,p,b[[m]],a,b$t,b$c),
    grid$p,grid$alpha,grid$method)
  grid
})
grid <- do.call(rbind,all)
stopifnot(max(grid$type_I_error[grid$method=="fisher"]-grid$alpha[grid$method=="fisher"]) < 1e-10)
utils::write.csv(grid,paste0(out,"-null.csv"),row.names=FALSE)
# Verify a full table using the actual production R statistics separately.
b <- tables(50)
score_r <- mapply(function(t,c) {
  if ((t+c) %in% c(0,100)) return(1)
  suppressWarnings(prop.test(c(t,c),c(50,50),correct=FALSE)$p.value)
},b$t,b$c)
fisher_r <- mapply(function(t,c) fisher.test(matrix(c(t,c,50-t,50-c),nrow=2))$p.value,b$t,b$c)
stopifnot(max(abs(b$score-score_r)) < 1e-12,max(abs(b$fisher-fisher_r)) < 1e-10)
ref <- risk(50,.5,.5,b$score,.05,b$t,b$c)
stopifnot(abs(ref-.0568890803367864)<1e-12)
# These are retrospective case checks, not a new exposed sizing method.
pairs <- data.frame(p0=c(.01,.1,.3,.5),p1=c(.12,.25,.45,.65))
first <- matrix(NA_integer_, nrow(pairs), 2, dimnames = list(NULL, c("score","fisher")))
for (n in 2:300) {
  b <- tables(n)
  for (i in seq_len(nrow(pairs))) for (m in colnames(first)) {
    if (is.na(first[i,m]) && risk(n,pairs$p0[i],pairs$p1[i],b[[m]],.05,b$t,b$c)>=.8) first[i,m] <- n
  }
  if (!anyNA(first)) break
}
comparison <- lapply(seq_len(nrow(pairs)),function(i) {
  p0 <- pairs$p0[i]; p1 <- pairs$p1[i]
  aspec <- trial_spec("binary",effect=p1-p0,p_control=p0)
  modeled <- sample_size(aspec)$data$n_per_arm
  common <- tables(modeled)
  data.frame(p0,p1,asymptotic_plan=modeled,
    analytical_power=trial_power(aspec,modeled)$data$power,
    enumerated_score_at_plan=risk(modeled,p0,p1,common$score,.05,common$t,common$c),
    enumerated_fisher_at_plan=risk(modeled,p0,p1,common$fisher,.05,common$t,common$c),
    first_score_n_2_to_300=first[i,"score"],first_fisher_n_2_to_300=first[i,"fisher"])
})
utils::write.csv(do.call(rbind,comparison),paste0(out,"-power.csv"),row.names=FALSE)
cat("Independent null cells:",nrow(grid),"; exhaustive stats parity at n=50; score fixture:",format(ref,digits=16),"\n")
print(aggregate(type_I_error ~ method, grid, max))
