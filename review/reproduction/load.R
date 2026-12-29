# Run from workspace with baseline extracted to scratch/before and candidate in fanyi.
pkgload::load_all("fanyi", quiet=TRUE)
load_one <- function(path) {
    e <- new.env(parent=asNamespace("fanyi"))
    sys.source(file.path(path,"R/translate.r"),e)
    for (name in c("vectorize_translator",".translate")) e[[name]] <- compiler::cmpfun(e[[name]])
    e$vectorize_translator
}
versions <- list(Before=load_one("scratch/before"),After=load_one("fanyi"))
