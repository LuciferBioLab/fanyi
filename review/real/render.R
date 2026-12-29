library(ggplot2)
library(grid)
font <- "Noto Sans CJK SC"
navy <- "#102D43"; grey <- "#486175"; blue <- "#0072B2"
versions <- c("Before","After")
cols <- c("#D55E00","#009E73")
metrics <- rbind(read.csv("Before.csv"),read.csv("After.csv"))
titles <- c(gap="Life expectancy by continent",mpg="Highway fuel economy by vehicle class",ship="Titanic survival by age group")
subtitles <- c(gap="Gapminder   /   142 countries, 1952–2007   /   Each cell shows median life expectancy across countries, in years.",
  mpg="US EPA fuel economy data   /   234 vehicle records, 1999 and 2008   /   Each dot represents a vehicle specification.",
  ship="R Titanic data   /   2,201 people in 32 frequency cells   /   Counts by age group and survival status.")
notes <- c(gap="All 60 cells and five bilingual labels agree across versions.",
 mpg="Raw output retained. The model mistranslates “suv” and “subcompact” in both versions.",
 ship="Each bar sums passenger and crew counts across sex and class.")
makeplot <- function(task,v) {
 p <- readRDS(paste0("../../scratch/",task,v,".rds"))
 if(task=="gap"){
 p <- p + geom_tile(width=4.98,height=.995,colour="white",linewidth=.65)+
   geom_text(aes(label=sprintf("%.1f",lifeExp),colour=lifeExp>=61),size=3.2,family=font)+
   scale_colour_manual(values=c(navy,"white"),guide="none")+
   scale_fill_gradientn(colours=c("#EFF7FA","#BDDFEB","#6AB3CE","#207BA3","#0B405E"),limits=c(35,85),name="Years",breaks=seq(35,85,10))+
   scale_x_continuous(breaks=seq(1952,2007,5),expand=c(0,0))+
   scale_y_discrete(expand=expansion(add=.50))+
   guides(fill=guide_colourbar(barwidth=unit(60,"mm"),barheight=unit(2.5,"mm"),title.position="left"))
 }else if(task=="mpg"){
 p <- p+geom_boxplot(orientation="y",width=.56,fill="#E7F3F8",colour="#44728F",outlier.shape=NA)+
   geom_point(position=position_jitter(width=0,height=.16,seed=702),alpha=.58,color=blue,size=1.65)+
   scale_x_continuous(limits=c(10,46),breaks=seq(10,45,5))+labs(x="Highway miles per gallon")
 }else{
 p <- p + geom_col(aes(fill=Survived),orientation="y",width=.52)+
  scale_fill_manual(values=c(No="#ADBFC8",Yes=blue))+labs(x="People")
 }
 p + theme_minimal(base_family=font,base_size=11)+labs(y=NULL)+
  theme(axis.title.x=if(task=="gap")element_blank() else element_text(size=10,colour=grey),
        axis.text=element_text(colour=navy,size=9.5),axis.text.y=element_text(size=10,margin=margin(r=6)),
        panel.grid.major.y=element_blank(),panel.grid.minor=element_blank(),
        panel.grid.major.x=element_line(color="#E3EBEF"),legend.position="bottom",
        legend.title=element_text(size=10),legend.text=element_text(size=9),
        plot.margin=margin(5,10,4,5))
}
txt <- function(x,y,t,size=11,col=navy,bold=FALSE,just="left")grid.text(t,x,y,just=just,
 gp=gpar(fontfamily=font,fontsize=size,col=col,fontface=if(bold)"bold" else "plain"))
draw <- function(task,pp) {
 grid.newpage()
 txt(.026,.943,titles[[task]],22,navy,TRUE)
 txt(.026,.876,subtitles[[task]],11,grey)
 txt(.973,.944,"FANYI    /    EN → ZH",11,blue,TRUE,"right")
 grid.lines(c(.026,.974),c(.832,.832),gp=gpar(col="#CBD9E0"))
 grid.lines(c(.5,.5),c(.14,.8),gp=gpar(col="#CBD9E0"))
 n <- metrics$calls[metrics$task==task]
 for(i in 1:2) {
  left <- c(.026,.519)[i]
  txt(left,.778,versions[i],15,cols[i],TRUE)
  txt(left+.455,.777,sprintf("%d translation requests",n[i]),12,navy,TRUE,"right")
  grid.rect(left,.716,width=.455,height=.018,just="left",gp=gpar(fill="#E7EEF1",col=NA))
  grid.rect(left,.716,width=.455*n[i]/max(n),height=.018,just="left",gp=gpar(fill=cols[i],col=NA))
  print(pp[[i]],vp=viewport(x=left+.2275,y=.412,width=.464,height=.53))
 }
 grid.lines(c(.026,.974),c(.129,.129),gp=gpar(col="#CBD9E0"))
 txt(.026,.084,sprintf("%.1f%% fewer requests",100*(1-n[2]/n[1])),12,blue,TRUE)
 txt(.215,.084,notes[[task]],10.5,navy)
 txt(.026,.036,"Local OPUS-MT   /   One HTTP request per model inference   /   Bars share a zero baseline. Both charts use the same scales.",9,grey)
}
for(task in names(titles)){
 pp <- lapply(versions,function(v)makeplot(task,v))
 stopifnot(identical(pp[[1]]$data,pp[[2]]$data),identical(ggplot_build(pp[[1]])$data,ggplot_build(pp[[2]])$data))
 for(i in 1:2) ggsave(paste0(task,versions[i],".png"),pp[[i]],width=7.5,height=3.6,dpi=320,bg="white",type="cairo")
 png(paste0(task,".png"),width=16,height=6.6,units="in",res=320,type="cairo",bg="white");draw(task,pp);dev.off()
 cairo_pdf(paste0(task,".pdf"),width=16,height=6.6,bg="white");draw(task,pp);dev.off()
}
