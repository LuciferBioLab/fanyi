# Run from /workspace. Fixed seeds, synthetic service, no live requests.
source("artifacts/reproduction/load.R")
one <- function(seed) {
    set.seed(seed)
    n <- sample(0:100, 1)
    pool <- c(NA_character_, "", " ", "NA", "a", "A", "a ", "東京", "🐟", "é", "e\u0301", "x\ny",
              replicate(sample(1:40,1), paste(sample(letters,6),collapse="")))
    x <- sample(pool,n,replace=TRUE)
    if (seed %% 2 == 0) names(x) <- sample(letters,n,replace=TRUE)
    if (seed %% 5 == 0) x <- factor(x)
    z <- unname(as.character(x))
    replies <- ifelse(runif(n)<0.25,"",paste0("reply-",seq_len(n)))
    # Independent oracle scans previous positions, without match or a keyed cache.
    test <- function(v) {
        expected <- character(n)
        wanted <- character()
        for(i in seq_along(z)) {
            prev <- seq_len(i-1L)
            hits <- prev[which(z[prev]==z[i] & nzchar(expected[prev]))]
            if(v=="After" && !is.factor(x) && !is.na(z[i]) && nzchar(z[i]) && length(hits)) {
                expected[i] <- expected[hits[1]]
            } else {
                wanted <- c(wanted,z[i])
                expected[i] <- replies[length(wanted)]
            }
        }
        sent <- character()
        service <- function(x,from,to) {
            sent <<- c(sent,unname(as.character(x)))
            structure(replies[length(sent)], class="qwen")
        }
        result <- versions[[v]](x,service)
        stopifnot(identical(sent,wanted),identical(result,expected))
        length(sent)
    }
    data.frame(seed,n,kind=if(is.factor(x))"factor" else "text",before=test("Before"),after=test("After"))
}
d <- do.call(rbind,lapply(12001:13000,one))
write.csv(d,"artifacts/reproduction/property.csv",row.names=FALSE)
print(aggregate(cbind(n,before,after)~kind,d,sum));print(table(d$kind))
