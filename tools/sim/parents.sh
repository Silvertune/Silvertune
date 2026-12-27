#!/bin/sh
# Ground Your Parents!: egyedül, tele utca, jövés-menés, segítés, gazdag játékos, hibás és hiányzó mentés; magonként egy, párhuzamosan.
cd "$(dirname "$0")/../.." || exit 1
out=$(mktemp -d); status=0; i=0
for run in "--players 1 --clumsy 0 --days 6" "--players 6 --clumsy 20 --days 5" "--players 6 --clumsy 70 --days 4" "--players 3 --chaos --days 10" \
  "--players 6 --chaos --visit --days 8" "--players 4 --rich --days 6" "--players 6 --rich --chaos --days 6" "--players 2 --nosave --days 3" \
  "--players 3 --flaky --days 4" "--players 1 --lazy --days 3" "--players 3 --chaos --slowrig 4 --days 6" "--players 7 --visit --days 3" \
  "--players 2 --touch --screen 390x844 --days 2" "--players 2 --touch --screen 844x390 --days 2"; do
  i=$((i + 1))
  (node tools/sim/run.mjs --game parents --seed $i $run > "$out/$i.txt" 2>&1; echo $? > "$out/$i.code") &
  [ $((i % ${JOBS:-$(nproc)})) = 0 ] && wait
done
wait
for n in $(seq 1 $i); do cat "$out/$n.txt"; [ "$(cat "$out/$n.code")" = 0 ] || { echo "  ^^^ HIBÁS FUTÁS"; status=1; }; done
rm -r "$out"
exit $status
