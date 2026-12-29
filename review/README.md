# fanyi · 重复标签翻译的实测对照

[查看已测试的代码提交](https://github.com/LuciferBioLab/fanyi/commit/77c8f500e3f84ffeaa21c027dff84dd62b88609f) · [原代码与修改后的完整函数](04_before_after_code.md) · [真实推理方法和复现步骤](real/README.md) · [离线图文报告，下载后打开](review.html)

## 为什么改

原版逐行调用翻译服务。Gapminder 的 60 个数据格只有 5 个洲名，同一标签每隔五行又会触发一次翻译。修改后用 `match(x, x)` 标识相同文本，在单次调用中复用第一个非空译文。若首次返回空串，后续相同文本仍可重新请求，已经返回的失败位置保持原值。直接去重后统一回填会丢失这个恢复机会。

## 实际模型与独立出图

每次 HTTP 请求都在本机运行一次 OPUS-MT 英中推理。耗时是四轮交替执行的中位数，包括翻译调用和结果整理，不含绘图。三对独立 PNG [哈希一致](real/verified.txt)。图上方的条表示请求次数。

| 任务 | 请求数 | 耗时（秒） |
|---|---:|---:|
| 全球预期寿命 | 60 → 5 | 4.668 → 0.445 |
| 汽车燃油经济性 | 234 → 7 | 19.7245 → 0.5935 |
| Titanic 生存人数 | 32 → 2 | 2.8495 → 0.1375 |

![Gapminder](real/gap.png)
![汽车燃油经济性](real/mpg.png)
![Titanic](real/ship.png)

## 适用范围和代价

![六组对照](real/coverage.png)

全唯一州名、原生区域因子均没有减少请求。相同区域转为字符后，50 次减至 4 次。缓存需要额外内存。随机模型的重复输出会共享首次非空译文。两版都保留了模型对 suv 等词的误译。未实测商业端点，不能据此预测线上延迟或费用。

[服务器逐次记录](real/requests.csv) · [四轮计时](real/timings.csv) · [对照组](real/control.csv) · [随机测试结果](reproduction/property.csv)

额外 1,000 组模拟输入覆盖 50,430 个位置，用逐项回看历史结果的独立算法验证请求顺序和输出。这些模拟数据未计入上表。要复测，请在本分支仓库根目录运行以下命令，需安装 DESCRIPTION 中的依赖及 pkgload。

~~~bash
tmp=$(mktemp -d)
mkdir -p "$tmp/scratch/before" "$tmp/fanyi" "$tmp/artifacts"
git archive 035fca7 | tar xf - -C "$tmp/scratch/before"
git archive 77c8f50 | tar xf - -C "$tmp/fanyi"
cp -R review/reproduction "$tmp/artifacts/"
(cd "$tmp" && Rscript artifacts/reproduction/property.R)
cmp review/reproduction/property.csv "$tmp/artifacts/reproduction/property.csv"
~~~
