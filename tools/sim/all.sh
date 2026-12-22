#!/bin/sh
# Több végigjátszás párhuzamosan, különböző véletlenekkel és játékosszámmal.
cd "$(dirname "$0")/../.." || exit 1
out=$(mktemp -d); status=0
i=0
for run in "--seed 1 --choice 1" "--seed 2 --choice 2 --nosave" "--seed 3 --start 2 --choice 3" "--seed 4 --players 2 --return" \
  "--seed 5 --players 4 --choice 3 --flaky" "--seed 6 --players 3 --rejoin" "--seed 7 --saved 3 --chapters 1" "--seed 8 --return --chapters 2"; do
  i=$((i + 1))
  (node tools/sim/run.mjs $run > "$out/$i.txt" 2>&1; echo $? > "$out/$i.code") &
done
wait
for n in $(seq 1 $i); do cat "$out/$n.txt"; [ "$(cat "$out/$n.code")" = 0 ] || status=1; done
rm -r "$out"
exit $status
