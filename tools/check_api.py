#!/usr/bin/env python3
"""Összeveti a szimulátorban engedélyezett Roblox-elemeket a hivatalos dokumentációval.

A szimulátor csak a saját listáján szereplő osztályokat és tulajdonságokat engedi, ez a szkript pedig azt nézi
meg, hogy a listán lévők a valódi Robloxban is léteznek-e, és szkriptből írhatók-e.
    git clone --depth 1 https://github.com/Roblox/creator-docs MAPPA
    python3 tools/check_api.py MAPPA
"""
import re
import subprocess
import sys
from functools import lru_cache
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
REF = Path(sys.argv[1]) / "content/en-us/reference/engine"
sim = (ROOT / "tools/sim/run.mjs").read_text()
problems = []


@lru_cache(None)
def load(name):
    path = REF / "classes" / f"{name}.yaml"
    return yaml.safe_load(path.read_text()) if path.exists() else None


@lru_cache(None)
def members(name):
    """név -> (fajta, címkék, írási jog), az ősökkel együtt"""
    data = load(name)
    if data is None:
        return None
    found = {}
    for parent in data.get("inherits") or []:
        found.update(members(parent) or {})
    for kind in ("properties", "methods", "events"):
        for item in data.get(kind) or []:
            security = item.get("security")
            write = security.get("write") if isinstance(security, dict) else security
            found[re.split(r"[.:]", item["name"])[-1]] = (kind, item.get("tags") or [], write)
    return found


strings = dict(re.findall(r'(?:const|,) (GUI|TXT|PART) = (.+?)(?=, TXT|;)', sim))
GUI = re.search(r'const GUI = "([^"]+)"', sim)[1]
TXT = GUI + re.search(r'TXT = GUI \+ "([^"]+)"', sim)[1]
PART = re.search(r'const PART = "([^"]+)"', sim)[1]
block = sim[sim.index("const CLASSES = {"):]
block = block[: block.index("\n};")]
count = 0
for name, expr in re.findall(r'(\w+): ((?:"[^"]*"|GUI|TXT|PART)(?: \+ "[^"]*")*)', block):
    if name == "Service":
        continue
    text = "".join({"GUI": GUI, "TXT": TXT, "PART": PART}.get(p, p.strip('"')) for p in re.split(r" \+ ", expr))
    known = members(name)
    if known is None:
        problems.append(f"nincs ilyen osztály: {name}")
        continue
    for prop in text.split():
        count += 1
        if prop not in known:
            problems.append(f"{name}.{prop}: nem létezik")
            continue
        kind, tags, write = known[prop]
        if kind != "properties":
            problems.append(f"{name}.{prop}: nem tulajdonság")
        elif f"{name}.{prop}" in ("Sound.IsPlaying", "Camera.ViewportSize"):
            continue  # csak olvassuk
        elif {"NotScriptable", "ReadOnly", "Deprecated"} & set(tags) or write not in (None, "None"):
            problems.append(f"{name}.{prop}: {tags} írás: {write}")

# Enumok: amit a szkriptek ténylegesen leírnak
for path in [*(ROOT / "src").rglob("*.luau"), *(ROOT / "town").rglob("*.luau"), *(ROOT / "hamster").rglob("*.luau")]:
    for enum, item in re.findall(r"Enum\.(\w+)\.(\w+)", path.read_text()):
        file = REF / "enums" / f"{enum}.yaml"
        count += 1
        if not file.exists():
            problems.append(f"{path.name}: nincs ilyen enum: {enum}")
        elif item not in {i["name"] for i in yaml.safe_load(file.read_text())["items"]}:
            problems.append(f"{path.name}: nincs ilyen: Enum.{enum}.{item}")

# Függvények és események: legalább egy osztálynak vagy adattípusnak legyen ilyenje, vagy legyen a mi kódunkban
have, old = set(), {}
for file in [*(REF / "classes").glob("*.yaml"), *(REF / "datatypes").glob("*.yaml"), *(REF / "libraries").glob("*.yaml")]:
    data = yaml.safe_load(file.read_text())
    for kind in ("methods", "events", "functions"):
        for item in data.get(kind) or []:
            short = re.split(r"[.:]", item["name"])[-1]
            if "Deprecated" in (item.get("tags") or []) or item.get("deprecation_message"):
                old.setdefault(short, []).append(f"{item['name']}: {(item.get('deprecation_message') or '').strip()[:140]}")
            else:
                have.add(short)
for folder in ("src", "town", "hamster"):
    files = {path: path.read_text() for path in (ROOT / folder).rglob("*.luau")}
    ours = {n for text in files.values() for n in re.findall(r"function [\w.]+[.:](\w+)", text)}
    for path, text in files.items():
        code = re.sub(r"--[^\n]*", "", text)
        for name in set(re.findall(r":(\w+)\(", code)) | set(re.findall(r"\.(\w+):(?:Connect|Once|Wait)\(", code)):
            count += 1
            if name in ours or name in have or name in ("Changed",):
                continue
            if name in old:
                print(f"  elavult, de még működik: {folder}/{path.name}: {name}")
            else:
                problems.append(f"{folder}/{path.name}: {name}: nem létezik")

print(f"{count} elem ellenőrizve")
for line in sorted(set(problems)):
    print("  " + line)
sys.exit(1 if problems else 0)
