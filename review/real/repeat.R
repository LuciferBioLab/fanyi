v <- commandArgs(TRUE)[1]
roundid <- as.integer(commandArgs(TRUE)[2])
src <- switch(v,Before="../../scratch/before",After="../../fanyi")
source("setup.R")
stopifnot(nzchar(translate("Warm up")))
for (task in c("gap","mpg","ship")) {
  p <- readRDS(paste0("../../scratch/",task,v,".rds"))
  col <- c(gap="continent",mpg="class",ship="Age")[[task]]
  ref <- p$data
  p$data[[col]] <- read.csv(paste0(task,v,".csv"))$source_label
  start <- nrow(read.csv("requests.csv"))
  tm <- system.time({out <- translate_ggplot(p,axis="y",from="en",to="zh")})[["elapsed"]]
  end <- nrow(read.csv("requests.csv"))
  req <- read.csv("requests.csv")[seq.int(start+1,end),]
  x <- p$data[[col]]
  stopifnot(identical(ref,out$data), identical(req$input,if(v=="Before") x else unique(x)))
  row <- data.frame(roundid,task,v,records=nrow(out$data),first=start+1,last=end,calls=end-start,
                    elapsed_s=tm,inference_s=sum(req$inference_ms)/1000)
  write.table(row,"timings.csv",sep=",",row.names=FALSE,col.names=!file.exists("timings.csv"),append=file.exists("timings.csv"))
}
