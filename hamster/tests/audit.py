#!/usr/bin/env python3
"""Sérült mentések keresése egy LETÖLTÖTT másolatban. Hálózatot nem használ, mentést nem módosít, csak jelentést ír ki.
    python3 audit.py MENTESEK.jsonl [--mer]
Bemenet, soronként egy játékos: {"key": "...", "versions": [{"time": mp, "coins":, "stars":, "bites":, "pet": {"species":, "food":}, "levels": {...}}, ...]}
--mer: a próbafájlokban benne van a helyes érték (truth) is; megméri, mennyit talál meg, és jelez-e tévesen.
Fokozatok:  biztos = más magyarázat nincs rá;  gyanús = embernek kell megnéznie;  a hallgatás NEM bizonyítja, hogy a mentés ép."""
import json, sys
from collections import Counter
F = ("coins", "stars", "bites")
def num(v, k): x = v.get(k); return x if isinstance(x, (int, float)) else 0
def pet(v): p = v.get("pet") or {}; return (num(p, "species"), num(p, "food"))
def audit(versions):
    """A találatok: (fokozat, mi, idő, {mező: többlet}, megjegyzés)"""
    vs, out = sorted(versions, key=lambda v: v.get("time", 0)), []; d = [None] + [{k: num(b, k) - num(a, k) for k in F} for a, b in zip(vs, vs[1:])]; chain = 1
    for i in range(1, len(vs)):
        a, b, x = vs[i - 1], vs[i], d[i]; t = b.get("time", 0)
        # Ugyanaz a növekmény még egyszer, ugyanazzal a hörcsöggel és szintekkel: megismételt írás. Falat mellett a hörcsög is nőtt volna.
        if i > 1 and x == d[i - 1] and x["bites"] > 0 and pet(a) == pet(b) and a.get("levels") == b.get("levels") and t - a.get("time", 0) < 60:
            chain += 1; out.append(("biztos", "megismételt írás", t, x, ""))
            if chain == 3: out.append(("gyanús", "a következő mentés is hozzáadhatta", t, x, "három egyforma írás után nem dönthető el"))
            continue
        chain = 1
        # Egyetlen mentésben legfeljebb egy-két csillag szerezhető; ha a régi összes csillag és falat újra megjelenik, a teljes vagyon duplázódott.
        if num(a, "stars") >= 2 and x["stars"] >= num(a, "stars") and x["bites"] >= .5 * num(a, "bites") and x["bites"] > 100:
            base = vs[i - 2] if i > 1 else a  # a betöltés a közben futó mentés előtti állapotot olvasta
            out.append(("biztos", "duplázódott teljes vagyon", t, {k: num(base, k) for k in F}, "")); continue
        if num(a, "bites") >= 300 and x["bites"] >= num(a, "bites"): out.append(("gyanús", "szokatlanul nagy ugrás", t, x, "kevés csillagnál nem bizonyítható"))
        if x["coins"] < 0 and x["bites"] == 0 and a.get("levels") == b.get("levels"): out.append(("gyanús", "kiadás új szint nélkül", t, {"coins": x["coins"]}, "kétszer fizetett szint lehet"))
        if pet(b) < pet(a): out.append(("gyanús", "a hörcsög visszalépett", t, {}, f"{pet(a)[0]}/{pet(a)[1]:.0f} után {pet(b)[0]}/{pet(b)[1]:.0f}; látogatásnál szabályos is lehet"))
    return out
def total(found, grade): return {k: sum(x[3].get(k, 0) for x in found if x[0] == grade and x[1] != "a hörcsög visszalépett") for k in F}
def main():
    rows = [json.loads(l) for l in open(sys.argv[1], encoding="utf8") if l.strip()]; seen = {r["key"]: audit(r["versions"]) for r in rows}
    if "--mer" in sys.argv:
        print("| Eset | Valóban sérült | Biztos találat | Ebből téves | Csak gyanús | Nem vette észre | A talált többlet pontos |\n|---|---|---|---|---|---|---|"); groups = {}
        for r in rows: groups.setdefault(r["key"].split("_")[2], []).append(r)
        false = 0
        for g, rs in groups.items():
            c = Counter()
            for r in rs:
                last, f = r["versions"][-1], seen[r["key"]]; real = {k: last[k] - r["truth"][k] for k in F}; hurt = any(real.values()) or pet(last) != pet(r["truth"]); sure, maybe = any(x[0] == "biztos" for x in f), any(x[0] == "gyanús" for x in f)
                c["sérült"] += hurt; c["biztos"] += sure; c["téves"] += sure and not real["bites"]; c["gyanús"] += maybe and not sure; c["néma"] += hurt and not sure and not maybe; c["pontos"] += sure and total(f, "biztos") == real
            false += c["téves"]; print(f"| {g} | {c['sérült']} / {len(rs)} | {c['biztos']} | {c['téves']} | {c['gyanús']} | {c['néma']} | {c['pontos']} |")
        print("\nTéves biztos találat:", false); return sys.exit(bool(false))
    for k, f in seen.items():
        for grade, what, t, extra, note in f: print(f"{k}\t{grade}\t{what}\t{t}\t{extra or ''}\t{note}")
    print(f"\n{len(rows)} játékos: biztosan sérült {sum(any(x[0] == 'biztos' for x in f) for f in seen.values())}, csak gyanús {sum(bool(f) and all(x[0] == 'gyanús' for x in f) for f in seen.values())}. Semmi nem módosult.")
if __name__ == "__main__": main()
