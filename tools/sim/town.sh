#!/bin/sh
# Wrongwick: minden szabály külön, aztán vegyes napok; négyesével párhuzamosan.
cd "$(dirname "$0")/../.." || exit 1
out=$(mktemp -d); status=0; i=0
for run in "--rule 1 --players 5" "--rule 2 --players 5" "--rule 3 --players 5" "--rule 4 --players 5" \
  "--rule 5 --players 5" "--players 1 --clumsy 0" "--players 10 --clumsy 50 --days 6" "--players 2 --nosave"; do
  i=$((i + 1))
  (node tools/sim/run.mjs --game town --seed $i $run > "$out/$i.txt" 2>&1; echo $? > "$out/$i.code") &
  [ $((i % 4)) = 0 ] && wait
done
wait
for n in $(seq 1 $i); do cat "$out/$n.txt"; [ "$(cat "$out/$n.code")" = 0 ] || status=1; done
rm -r "$out"
exit $status
