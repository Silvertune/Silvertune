#!/bin/sh
# Feed the Giant Hamster!: egyedül, többen, jövés-menéssel, mentéssel, hibázó mentéssel és teljes újraindulással.
# Egymástól független futások, egyszerre négy; a leghosszabbak indulnak elsőnek.
cd "$(dirname "$0")/../.." || exit 1
out=$(mktemp -d); export out
xargs -P 4 -I{} sh -c 'set -- {}; node tools/sim/run.mjs --game hamster --seed "$@" > "$out/$1.txt" 2>&1 || touch "$out/hiba"; cat "$out/$1.txt"' <<LIST
9 --species 6 --upgrades 12 --players 3 --launches 2
10 --players 4 --chaos --stage 7 --upgrades 8 --launches 3
5 --players 3 --chaos --flaky
4 --players 6 --chaos
8 --players 12 --stage 6 --upgrades 6
2 --players 4 --launches 2
3 --idle 55
1 --launches 2
6 --players 2 --nosave
7 --resume --launches 1
11 --stage 8 --species 4 --upgrades 10 --touch --screen 390x844
LIST
status=0; [ -e "$out/hiba" ] && status=1
rm -r "$out"
exit $status
