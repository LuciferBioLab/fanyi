pkgload::load_all(src,quiet=TRUE)
library(ggplot2)
options(yulab_translate_source="dsk")
spec <- getFromNamespace(".fanyi_llm_specs","fanyi")
spec$dsk$base_url <- "http://127.0.0.1:18753/v1"
assignInNamespace(".fanyi_llm_specs",spec,"fanyi")
Sys.setenv(DEEPSEEK_API_KEY="local-only")
