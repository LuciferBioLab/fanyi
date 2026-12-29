#!/bin/bash
# Run in an unpacked copy of artifacts/real from the full review package.
set -euo pipefail
repo=$(git rev-parse --show-toplevel)
base=$(mktemp -d)
echo "Run directory: $base"
mkdir -p "$base/scratch/before" "$base/fanyi" "$base/artifacts/real"
git -C "$repo" archive 035fca723b71649650382ee5cfcecb0766e3777f | tar xf - -C "$base/scratch/before"
git -C "$repo" archive 77c8f500e3f84ffeaa21c027dff84dd62b88609f | tar xf - -C "$base/fanyi"
cp *.R *.py repeat.sh "$base/artifacts/real/"
cd "$base/artifacts/real"
curl -fsSL https://raw.githubusercontent.com/jennybc/gapminder/main/inst/extdata/gapminder.tsv -o gapminder.tsv
curl -fsSL https://argos-net.com/v1/translate-en_zh-1_9.argosmodel -o ../../scratch/zh.zip
sha256sum -c <<'SUMS'
433e7c4f034d87fbe2353161e05f18646d7999452f801a4e1f0378522b9850ab  ../../scratch/zh.zip
f74275b4a2f4a7c8e3a09a752f9d6e43d1759d78d5cbfdebaaa3e1a6efc68f78  gapminder.tsv
SUMS
unzip -q ../../scratch/zh.zip -d ../../scratch
python server.py ../../scratch/translate-en_zh-1_9 >server.log 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for i in {1..60}; do test -f requests.csv && break; sleep 1; done
kill -0 "$pid"
test -f requests.csv
Rscript -e 'src="../../fanyi";source("setup.R");print(translate(c("Earth","Earth")))'
for v in Before After; do Rscript task.R "$v"; done
bash repeat.sh
for v in After Before; do Rscript control.R "$v"; done
Rscript render.R
python verify.py
