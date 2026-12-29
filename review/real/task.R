v <- commandArgs(TRUE)[1]
src <- switch(v,Before="../../scratch/before",After="../../fanyi")
source("setup.R")
g <- read.delim("gapminder.tsv")
stopifnot(nrow(g)==1704L,length(unique(g$country))==142L)
d <- aggregate(lifeExp~continent+year,g,median)
cars <- as.data.frame(ggplot2::mpg)
titanic <- as.data.frame(Titanic, stringsAsFactors=FALSE)
titanic$Age <- as.character(titanic$Age)
stopifnot(nrow(d)==60,nrow(cars)==234,nrow(titanic)==32)
plots <- list(
  gap=ggplot(d,aes(year,continent,fill=lifeExp)),
  mpg=ggplot(cars,aes(hwy,class)),
  ship=ggplot(titanic,aes(Freq,Age)))
ans <- list()
for (task in names(plots)) {
 p <- plots[[task]]
 col <- c(gap="continent",mpg="class",ship="Age")[[task]]
 input <- p$data[[col]]
 count <- function() nrow(read.csv("requests.csv"))
 start <- count()
 tm <- system.time({out <- translate_ggplot(p,axis="y",from="en",to="zh")})[["elapsed"]]
 end <- count()
 req <- read.csv("requests.csv")[seq.int(start+1,end),]
 stopifnot(identical(req$input,if(v=="Before") input else unique(input)),
           all(nzchar(req$output)), !anyNA(out$data[[col]]))
 ans[[task]] <- data.frame(task,v,records=nrow(p$data),first=start+1,last=end,calls=end-start,
                          elapsed_s=tm,inference_s=sum(req$inference_ms)/1000)
 print(ans[[task]])
 write.csv(data.frame(source_label=input,out$data),paste0(task,v,".csv"),row.names=FALSE)
 saveRDS(out,paste0("../../scratch/",task,v,".rds"))
}
write.csv(do.call(rbind,ans),paste0(v,".csv"),row.names=FALSE)
