# 用实际英中模型翻译 ggplot 坐标轴

原版 035fca7 和修改版 77c8f50 各自启动 R 进程。复测期间没有调整生产代码，也未根据数据名称、类别、译文或模型输出定制优化逻辑。

## 数据与图
- [Gapminder](https://github.com/jennybc/gapminder/blob/main/inst/extdata/gapminder.tsv) 的 1,704 条观测按洲和年份计算国家预期寿命的中位数。142 国、12 个时点、5 个洲，不做人口加权。gap.png / gap.pdf 展示全部 60 个单元格。每个标签直接来自 translate_ggplot，括号内英文由该函数保留。
- [ggplot2::mpg](https://ggplot2.tidyverse.org/reference/mpg.html) 的全部 234 行，纵轴是原始车辆类别，横轴是高速公路每加仑英里数。箱线图上叠加原始点，固定纵向抖动种子 702。mpg.png / mpg.pdf 保留了模型把 suv 译成“苏维埃”、把 subcompact 译成“子协议”等问题。此图用于回归审查，不能直接作为校订过的中文车评。
- [datasets::Titanic](https://stat.ethz.ch/R-manual/R-devel/library/datasets/html/Titanic.html) 32 个频数单元格，共 2,201 人。按年龄和是否获救汇总。Age 在两版输入均显式转为字符，故结果仅代表字符路径。ship.png / ship.pdf 给出真实人数。
- [datasets::state](https://stat.ethz.ch/R-manual/R-devel/library/datasets/html/state.html) 额外对照。州名全部唯一。州所在区域分别保留原生 factor 或转换为字符，使用同样的 50 个州。两版都保留未经校订的模型译文。

## 推理与计时边界
R 4.5.0、ggplot2 3.5.1、aisdk 1.4.12。setup.R 只在实验 R 进程中将 dsk 的 base_url 指向本机环回端口。沿用 translate_ggplot → translate → dsk_translate → vectorize_translator → .translate → aisdk 的调用链，未替换翻译函数、重试或 S3 提取。server.py 解析标准提示中的原文，每次 POST 都执行一次独立 OPUS-MT 推理。该适配器只处理此次英中任务，不是通用聊天引擎。没有服务端缓存、词表替换、人工延时或收费 API。没有请求 DeepSeek 商业服务。翻译准确度及云服务费用不在本次结论内。

Before.csv 和 After.csv 是首次实际出图任务的记录。后续 timings.csv 的 4 轮在独立 R 进程预热后交替先后顺序。计时覆盖 translate_ggplot 整个调用，包括客户端、HTTP、模型和结果整理，不含模型加载、PDF 或 PNG 保存。各次都检查输出和请求序列。首轮与预热探针不纳入四轮中位数。control.csv 仅单次验证边界，不据此推断加速。requests.csv 是按实际调用顺序保存的源文本、译文、模型耗时与 token 数，first 和 last 对应闭区间。图上的请求条在每组内按相同比例绘制。不同版本单独导出的原图见 *Before.png 和 *After.png。图中相同的数据和译文是期望结果，不能据此判断模型译文正确。

## 复现
在包含两个提交历史的本分支 review/real 目录 运行 bash reproduce.sh。脚本在新临时目录中解包两版源码、校验数据及模型、启动本地服务、运行两版任务、复测并重新绘图。安装 R 依赖见上级 sessionInfo.txt，需 Noto Sans CJK SC 和 Cairo。Python 3.12 使用 ctranslate2 4.9.5、sentencepiece 0.2.3、numpy 2.3.5、matplotlib 3.10.8 及 PyYAML。请保持本地端口 18753 空闲。脚本按已执行步骤整理，未重复下载再完整跑一遍。

[Argos English–Chinese 1.9](https://argos-net.com/v1/translate-en_zh-1_9.argosmodel) 模型权重未打入交付包。OPUS-MT 原模型署名与 CC BY 4.0 说明见 MODEL.md。来源数据的 SHA-256 和模型文件摘要均在 reproduce.sh 中。

## 本次结果
服务器记录 1,965 次真实本机 POST，其中 11 次为预热和探针。verify.py 核对请求 ID 区间、每次推理记录、六组 CSV、三对独立 PNG。verified.txt 保存摘要。render.R 另外对照两版 ggplot 数据和构建后的每一层。相同的模型错误可能出现在两版中，结果相同仅说明此次数据下保持了原版行为。

| 数据 | 请求数 | 预热后 4 轮中位耗时（秒） |
|---|---|---|
| Gapminder | 60 → 5 | 4.668 → 0.445 |
| mpg | 234 → 7 | 19.7245 → 0.5935 |
| Titanic | 32 → 2 | 2.8495 → 0.1375 |

州名 50 → 50，区域因子 50 → 50，区域字符向量 50 → 4。原生因子未优化，字符转换仅用于额外对照。全部计时和四分位见 summary.csv 与 timings.csv。不能把这三组重复率下的提速推广到全唯一输入或商业后端。
