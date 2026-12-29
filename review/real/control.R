v <- commandArgs(TRUE)[1]
src <- switch(v,Before="../../scratch/before",After="../../fanyi")
source("setup.R")
stopifnot(nzchar(translate("Warm up")))
d <- data.frame(state=state.name,region=state.region,population=state.x77[,"Population"])
for(k in c("state","region","character_region")) {
 if(k=="character_region") d$region <- as.character(d$region)
 p <- if(k=="state") ggplot(d,aes(population,state)) else ggplot(d,aes(population,region))
 n <- nrow(read.csv("requests.csv"))
 elapsed <- system.time(out <- translate_ggplot(p,axis="y",from="en",to="zh"))[["elapsed"]]
 end <- nrow(read.csv("requests.csv"))
 x <- if(k=="state") d$state else d$region
 expected <- if(v=="After" && is.character(x)) unique(x) else as.character(x)
 calls <- read.csv("requests.csv")[seq.int(n+1,end),]
 stopifnot(identical(calls$input,expected),all(nzchar(calls$output)),identical(out$data$population,d$population))
 write.csv(out$data,paste0(k,v,".csv"),row.names=FALSE)
 row <- data.frame(task=k,v,records=nrow(d),first=n+1,last=end,calls=end-n,elapsed_s=elapsed)
 write.table(row,"control.csv",sep=",",row.names=FALSE,col.names=!file.exists("control.csv"),append=file.exists("control.csv"))
}
