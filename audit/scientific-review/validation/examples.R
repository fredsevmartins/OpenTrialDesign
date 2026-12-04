library(OpenTrialDesign)
out <- commandArgs(TRUE)[1]
repo <- "/opt/OpenTrialDesign"
catalog <- read.csv(system.file("examples/catalog.csv",package="OpenTrialDesign"))
fixtures <- c(catalog$id, sub("\\.R$","",basename(list.files(file.path(repo,"inst/examples"),"^EXT-.*\\.R$",full.names=TRUE))))
rows <- lapply(fixtures,function(id){
  warnings <- character()
  is_td <- startsWith(id,"TD")
  run <- function(){
    if (is_td) return(run_example(id, nsim=100, seed=2026))
    result <- source(file.path(repo,"inst/examples",paste0(id,".R")),local=new.env())$value
    if(inherits(result,"otd_result")) result else stop("script did not return an otd_result")
  }
  x <- tryCatch(withCallingHandlers(run(),warning=function(w) {
      warnings <<- c(warnings,conditionMessage(w)); invokeRestart("muffleWarning")
    }),error=identity)
  data.frame(id=id,status=if(inherits(x,"otd_result")) "PASS" else "FAIL",
    kind=if(inherits(x,"otd_result")) x$kind else conditionMessage(x),
    engine=if(inherits(x,"otd_result")) paste(x$provenance$engine,collapse="+") else "",
    method=if(inherits(x,"otd_result")) x$provenance$method else "",
    warnings=paste(warnings,collapse=" | "))
})
write.csv(do.call(rbind,rows),out,row.names=FALSE)
