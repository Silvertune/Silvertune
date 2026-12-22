#!/bin/sh
# Több végigjátszás párhuzamosan, különböző véletlenekkel és játékosszámmal.
cd "$(dirname "$0")/../.." || exit 1
out=$(mktemp -d); status=0
i=0
for run in "--seed 1" "--seed 2" "--seed 3 --start 2" "--seed 4 --players 2" "--seed 5 --players 4" "--seed 6 --players 3 --start 2"; do
  i=$((i + 1))
  (node tools/sim/run.mjs $run "$@" > "$out/$i.txt" 2>&1; echo $? > "$out/$i.code") &
done
wait
for n in $(seq 1 $i); do cat "$out/$n.txt"; [ "$(cat "$out/$n.code")" = 0 ] || status=1; done
rm -r "$out"
exit $status
