# vectorize_translator · R/translate.r
原版 035fca723b71649650382ee5cfcecb0766e3777f，第 217–229 行。每个位置无条件发起翻译。
~~~r
vectorize_translator <- function(x, .fun, from = 'en', to = 'zh') {

    res <- character(length(x))
    for (i in seq_along(x)) {
        res[i] <- .translate(x[i], .fun = .fun, from = from, to = to)
    }

    if (length(res) > 0L && all(res == "")) {
        message("No valid result found.\nPlease check your network and credentials (appid and key).\n")
    }

    return(res)
}
~~~
修改版 77c8f500e3f84ffeaa21c027dff84dd62b88609f，第 221–247 行。索引只在本次调用有效，空结果保留后续重试机会。
~~~r
vectorize_translator <- function(x, .fun, from = 'en', to = 'zh') {

    res <- character(length(x))
    reuse <- is.character(x) && !is.object(x) && anyDuplicated(x) > 0L
    if (reuse) {
        key <- match(x, x)
        cache <- character(length(x))
    }

    for (i in seq_along(x)) {
        if (reuse && nzchar(cache[key[i]])) {
            res[i] <- cache[key[i]]
        } else {
            res[i] <- .translate(x[i], .fun = .fun, from = from, to = to)
            # Leave missing inputs and empty results eligible for another attempt.
            if (reuse && !is.na(x[i]) && nzchar(x[i]) && nzchar(res[i])) {
                cache[key[i]] <- res[i]
            }
        }
    }

    if (length(res) > 0L && all(res == "")) {
        message("No valid result found.\nPlease check your network and credentials (appid and key).\n")
    }

    return(res)
}
~~~
完整 unified diff（含帮助与测试）
~~~diff
diff --git a/R/translate.r b/R/translate.r
index 44c094d..f312245 100644
--- a/R/translate.r
+++ b/R/translate.r
@@ -144,6 +144,10 @@ fanyi_has_appkey <- function(source) {
 #' Translate query sentences
 #'
 #' This function use online translator API (one of Baidu, bing, youdao, volcengine, caiyun, tencent and LLM) to translate query sentences
+#'
+#' Within one call, repeated non-empty strings in a plain character vector
+#' share the first non-empty translation. This also applies to LLMs, which
+#' may otherwise produce different translations for the same text.
 #' @title translate
 #' @rdname translate
 #' @param x query sentences
@@ -217,8 +221,22 @@ translate_ggplot <- function(plot, axis = "xy", from="en", to="zh") {
 vectorize_translator <- function(x, .fun, from = 'en', to = 'zh') {

     res <- character(length(x))
+    reuse <- is.character(x) && !is.object(x) && anyDuplicated(x) > 0L
+    if (reuse) {
+        key <- match(x, x)
+        cache <- character(length(x))
+    }
+
     for (i in seq_along(x)) {
-        res[i] <- .translate(x[i], .fun = .fun, from = from, to = to)
+        if (reuse && nzchar(cache[key[i]])) {
+            res[i] <- cache[key[i]]
+        } else {
+            res[i] <- .translate(x[i], .fun = .fun, from = from, to = to)
+            # Leave missing inputs and empty results eligible for another attempt.
+            if (reuse && !is.na(x[i]) && nzchar(x[i]) && nzchar(res[i])) {
+                cache[key[i]] <- res[i]
+            }
+        }
     }

     if (length(res) > 0L && all(res == "")) {
diff --git a/man/translate.Rd b/man/translate.Rd
index d932c19..aa4b0e1 100644
--- a/man/translate.Rd
+++ b/man/translate.Rd
@@ -56,6 +56,10 @@ Translate query sentences
 }
 \details{
 This function use online translator API (one of Baidu, bing, youdao, volcengine, caiyun, tencent and LLM) to translate query sentences
+
+Within one call, repeated non-empty strings in a plain character vector
+share the first non-empty translation. This also applies to LLMs, which
+may otherwise produce different translations for the same text.
 }
 \examples{
 \dontshow{if (fanyi_has_appkey('baidu')) withAutoprint(\{ # examplesIf}
diff --git a/tests/testthat/test-translate.R b/tests/testthat/test-translate.R
index 6fcc80e..9f21daf 100644
--- a/tests/testthat/test-translate.R
+++ b/tests/testthat/test-translate.R
@@ -44,3 +44,36 @@ test_that("persistent NA becomes an empty string, not a missing ggplot level", {
     expect_false(anyNA(levels(p2$data$gene)))
     expect_equal(length(levels(p2$data$gene)), 3L)
 })
+
+test_that("successful translations are reused only within one call", {
+    requests <- character()
+    mock <- function(x, from, to) {
+        requests <<- c(requests, unname(x))
+        structure(paste(from, to, x), class = "qwen")
+    }
+    x <- c(first = "a", second = "b", third = "a")
+    expect_identical(vectorize_translator(x, mock), c("en zh a", "en zh b", "en zh a"))
+    expect_identical(requests, c("a", "b"))
+    expect_identical(vectorize_translator("a", mock, to = "fr"), "en fr a")
+    expect_identical(requests, c("a", "b", "a"))
+})
+
+test_that("an empty result allows a later occurrence to succeed", {
+    calls <- 0L
+    mock <- function(x, ...) {
+        calls <<- calls + 1L
+        structure(if (calls == 1L) "" else "ok", class = "qwen")
+    }
+    expect_identical(vectorize_translator(rep("a", 3), mock), c("", "ok", "ok"))
+    expect_identical(calls, 2L)
+})
+
+test_that("missing and empty inputs still reach the provider", {
+    calls <- 0L
+    mock <- function(x, ...) {
+        calls <<- calls + 1L
+        structure(as.character(calls), class = "qwen")
+    }
+    x <- rep(c(NA_character_, "", "text"), 2)
+    expect_identical(vectorize_translator(x, mock), c("1", "2", "3", "4", "5", "3"))
+})
~~~
