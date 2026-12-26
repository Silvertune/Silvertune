#!/bin/sh
# Wrongwick: minden szabály külön, vegyes napok, jövés-menés, videós linkek és késős internet; négyesével párhuzamosan.
cd "$(dirname "$0")/../.." || exit 1
out=$(mktemp -d); status=0; i=0
for run in "--rule 1 --players 5" "--rule 2 --players 5" "--rule 3 --players 5" "--rule 4 --players 5" \
  "--rule 5 --players 5" "--rule 6 --players 5" "--rule 7 --players 5" "--rule 8 --players 5" "--rule 9 --players 5" \
  "--rule 10 --players 5" "--players 1 --clumsy 0 --days 10" "--players 10 --clumsy 50 --days 11" "--players 2 --nosave" \
  "--players 4 --chaos --days 14" "--players 4 --chaos --links --days 10" "--players 3 --chaos --slowrig 1.5 --days 11" \
  "--players 5 --lag 0.15 --clumsy 0 --days 11"; do
  i=$((i + 1))
  (node tools/sim/run.mjs --game town --seed $i $run > "$out/$i.txt" 2>&1; echo $? > "$out/$i.code") &
  [ $((i % 4)) = 0 ] && wait
done
wait
for n in $(seq 1 $i); do cat "$out/$n.txt"; [ "$(cat "$out/$n.code")" = 0 ] || status=1; done
rm -r "$out"
exit $status
