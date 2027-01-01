#!/usr/bin/env python3
"""A két mentési javítás próbája: eredeti, csak a 9., csak a 10., és együtt. Ideiglenes másolatokban fut, a repót csak olvassa.
    python3 hamster/tests/saves.py [--patch MAPPA] [verseny] [hosszu] [--ism 100] [--esetek R1,R2] [--menet 24]
verseny: hét versenyhelyzet, esetenként --ism ismétlés, 2-4 játékos.   hosszu: --menet darab 35 virtuális perces játék.
--patch nélkül a két patch az ág két commitjából készül ("Mentes-patch: 9" és "Mentes-patch: 10" sor a commit üzenetében)."""
import json, os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
HERE = Path(__file__).resolve().parent; REPO = HERE.parents[1]; BASE = "01da9c2"; A = sys.argv[1:]; opt = lambda n, d: A[A.index(n) + 1] if n in A else d
P9, P10 = "9", "10"; VAR = {"eredeti": [], "csak 9.": [P9], "csak 10.": [P10], "9. és 10.": [P9, P10]}
NAMES = {"R1": "időzített mentés belépés közben", "R2": "felszállás utáni mentés belépés közben", "R3": "szerverleállás belépés közben", "R4": "tétlen gazda, a barátai etetnek", "R5": "tétlen gazda kilép az időzített mentés előtt", "R6": "tétlen látogató (nem változhat)", "R7": "gyors visszalépés lassú mentésnél"}
# --verziok a=COMMIT,b=COMMIT: patchek helyett kész változatok; az utolsónak hibátlannak kell lennie. R8: a tároló beírja az adatot, de hibát jelez.
REFS = dict(v.split("=") for v in opt("--verziok", "").split(",") if v); LAST, FIRST = (list(REFS)[-1], list(REFS)[0]) if REFS else ("9. és 10.", "eredeti")
if REFS: VAR = {k: [] for k in REFS}; NAMES["R8"] = "a tároló beírja, de hibát jelez, visszalépés"
sh = lambda *a, **k: subprocess.run(a, check=True, capture_output=True, **k).stdout
def diff(n):
    """A patch szövege: a megadott mappából, vagy a commitból."""
    if "--patch" in A: return next(Path(opt("--patch", "")).glob(f"{n}-*.patch")).read_bytes()
    c = sh("git", "-C", str(REPO), "log", "--format=%H", "--extended-regexp", f"--grep=^Mentes-patch: {n}$", "-1").decode().strip(); return sh("git", "-C", str(REPO), "diff", f"{c}^", c, "--", "hamster/src")
def copy(root, name, patches):
    out = root / name; out.mkdir(); sh("tar", "x", "-C", str(out), input=sh("git", "-C", str(REPO), "archive", REFS.get(list(VAR)[int(name[1:])], BASE), "hamster", "tools")); sh("git", "init", "-q", cwd=out)
    for p in patches: sh("git", "apply", "-", input=diff(p), cwd=out)
    for f in (out / "hamster/src/client").glob("*.luau"): f.unlink()
    p = out / "tools/sim/run.mjs"; t = p.read_text(); boom = 'throw new Error("DataStore: szándékos hiba")'
    for a, b in (("*GetAsync(k) { yield { wait: 0.3 }; flaky(); return [fromJson(store[k])]; }", "*GetAsync(k) { const d = DS.get(k); yield { wait: d[0] }; if (d[2]) " + boom + "; const raw = store[k] === undefined ? undefined : JSON.parse(JSON.stringify(store[k])); yield { wait: d[1] }; DS.got(k, raw); return [fromJson(raw)]; }"),
                 ("*UpdateAsync(k, f) { yield { wait: 0.3 }; flaky(); const [v] = yield* R.call(f, [fromJson(store[k])]); store[k] = toJson(v); return [v]; }", "*UpdateAsync(k, f) { const d = DS.put(k); try { yield { wait: d[0] }; if (d[2]) " + boom + "; const [v] = yield* R.call(f, [fromJson(store[k])]); if (v !== undefined && v !== null) { store[k] = toJson(v); DS.commit(k, store[k]); } yield { wait: d[1] }; if (d[3]) throw new Error('DataStore: szándékos hiba, pedig beírta'); return [v]; } finally { DS.end(k); } }"),
                 ("BindToClose: function* () { return []; }", "BindToClose: function* (f) { const o = current; globalThis.CLOSE = () => spawn(f, [], o); return []; }"), ("default({ players,", "default({ Inst, players,")): assert t.count(a) == 1, a; t = t.replace(a, b)
    p.write_text(t); shutil.copy(HERE / "saves.mjs", out / "tools/sim/hamster.mjs"); return out
def run(folder, case, seed):
    r = subprocess.run(["node", "tools/sim/run.mjs", "--game", "hamster", "--players", "1", "--eset", case, "--letszam", str(2 + seed % 3), "--seed", str(seed), *(["--bizonytalan"] if "--bizonytalan" in A else [])], cwd=folder, capture_output=True, text=True, timeout=600); line = next((l for l in r.stdout.splitlines() if l.startswith("{")), None)
    if not line: raise SystemExit(f"Összeomlott: {folder.name} {case} {seed}\n{(r.stdout + r.stderr)[-900:]}")
    return json.loads(line)
def kinds(rs):
    n = {}
    for r in rs:
        for k in {b.split(":")[0] for b in r["bad"]}: n[k] = n.get(k, 0) + 1
    return "; ".join(f"{k} {v}x" for k, v in sorted(n.items(), key=lambda x: -x[1]))
def main():
    root = Path(tempfile.mkdtemp(prefix="hamster-mentes-")); f = {v: copy(root, f"v{i}", p) for i, (v, p) in enumerate(VAR.items())}; problems = []; out = {}; parts = [a for a in A if a in ("verseny", "hosszu")] or ["verseny", "hosszu"]
    with ThreadPoolExecutor(int(os.environ.get("MAG", 4))) as pool:
        for part in parts:
            cases, reps = (opt("--esetek", ",".join(NAMES)).split(","), int(opt("--ism", 100))) if part == "verseny" else (["hosszu"], int(opt("--menet", 24))); jobs = [(v, c, s) for c in cases for v in f for s in range(1, reps + 1)]; res = dict(zip(jobs, pool.map(lambda j: run(f[j[0]], *j[1:]), jobs))); out |= {" / ".join(map(str, k)): r for k, r in res.items()}
            print(f"\n**{'Versenyhelyzetek' if part == 'verseny' else 'Hosszú játékmenetek, 35 virtuális perc'}**: hibás futások {reps}-ból\n\n| Eset | " + " | ".join(f) + " |\n|---|" + "---|" * len(f))
            for c in cases: print(f"| {c} {NAMES.get(c, '')} | " + " | ".join(str(sum(bool(res[v, c, s]["bad"]) for s in range(1, reps + 1))) for v in f) + " |")
            for c in cases:
                for v in f:
                    rs = [res[v, c, s] for s in range(1, reps + 1)]; k = kinds(rs); ex = next((r for r in rs if r["bad"]), None)
                    if k: print(f"\n- {c}, {v}: {k}\n  - példa: seed {ex['seed']}, {ex['letszam']} játékos: {ex['bad'][0]}")
                    if any(r["errors"] for r in rs): problems.append(f"{c} {v}: Lua-hiba {next(r['errors'] for r in rs if r['errors'])}")
                    if v == LAST and k: problems.append(f"{c} együtt: {k}")
            # A látogató hörcsögének szabálya: a javított változat ugyanazt menti neki, mint az eredeti.
            n = d = 0
            for c in cases:
                for s in range(1, reps + 1):
                    a, b = res[FIRST, c, s]["vege"], res[LAST, c, s]["vege"]
                    for i in b:
                        if part == "verseny" and "látogató" in b[i][4]:
                            n += 1
                            if a[i][3] != b[i][3]: d += 1; print(f"  látogató eltér: {c} seed {s}: eredeti {a[i][3]}, javított {b[i][3]}, {b[i][4]}") if d < 6 else None
            if n: print(f"\nLátogatók mentett hörcsöge az eredetiben és a javítottban: {n} összevetve, {d} eltér")
            tot = {}
            for j, r in res.items():
                if j[0] == LAST:
                    for k, v in r["stat"].items(): tot[k] = tot.get(k, 0) + v
            print("\nA javított változat összesítve: " + json.dumps(tot, ensure_ascii=False))
    if "--json" in A: Path(opt("--json", "")).write_text(json.dumps(out, ensure_ascii=False))
    for p in problems: print("NEM VÁRT:", p)
    print("\nEREDMÉNY:", "HIBÁS" if problems else f"{LAST}: minden esetben jó"); shutil.rmtree(root); sys.exit(bool(problems))
main()
