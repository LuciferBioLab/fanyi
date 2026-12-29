set -e
for r in 1 2 3 4; do
 if [ "$((r%2))" = 1 ]; then order="After Before"; else order="Before After"; fi
 for v in $order; do Rscript repeat.R "$v" "$r"; done
done
