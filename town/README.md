# Wrongwick

Többjátékos Roblox-játék az „In this town...” videókhoz. Minden nap új szabály van, félúton csavarral.
Aki megszegi, azt elviszi a Felügyelő, és a toronyból nézi tovább a napot.
Aki menet közben érkezik, azonnal beszáll. Aki egy videó linkjéről jön, annak a videó szabálya kerül sorra.

**Közzététel lépésről lépésre: [PUBLISH.md](PUBLISH.md)** (ikon és borítóképek: `art/`)

| # | Szabály | Csavar |
|---|---|---|
| 1 | Never stand still | harangszóra meg kell dermedni |
| 2 | No shadows after 8 PM | több lámpa, gyorsabb Felügyelő |
| 3 | Everyone must smile | ketten vannak |
| 4 | Never knock twice | az ajtók színe és száma helyet cserél |
| 5 | One neighbour isn't human | elkezdi keresni azt, aki még nem találta meg |
| 6 | Nobody looks up | ha szól, a földre kell nézni; a csavar után alulról is jöhet, olyankor felfelé |
| 7 | Count your neighbours | az arc nélkülit nem szabad beleszámolni |
| 8 | Always wave back | a Felügyelőnek viszont tilos visszainteni |
| 9 | Lies make you smaller | a Felügyelő a kicsikre vadászik |
| 10 | Never the black door | az ajtók a harang előtt színt váltanak |

**A játékosok hatalma**
- *Felügyelő:* legalább 3 játékosnál az 1., 2., 3., 6., 8. és 9. szabálynál valaki a Felügyelő bőrébe bújik. Csak azt viheti el,
  aki épp megszegi a szabályt (piros körvonal, gomb vagy F). Ha ártatlanra csap le, pár másodpercre lelassul.
- *Szabályválasztás:* a szünetben a leghosszabb sorozattal rendelkező játékos három szabályból választja ki a holnapit.

## Kipróbálás

1. Töltsd le a repó gyökeréből a `Wrongwick.rbxlx` fájlt, és nyisd meg Roblox Studióban.
2. Nyomj **Play**t. A város csak ekkor épül fel.

Frissítés később (Stop után, a parancssorban; **csak a Wrongwick pályában** futtasd):

```lua
local h=game:GetService("HttpService") h.HttpEnabled=true loadstring(h:RequestAsync({Url="https://api.github.com/repos/Silvertune/Silvertune/contents/tools/studio_update.luau?ref=claude/eager-fermi-ru4zch",Headers={Accept="application/vnd.github.raw"}}).Body)("Wrongwick")
```

Felügyelő egyedül próbálva: `Config.Warden.Players` legyen 1 (`src/shared/Config.luau`).
Egy adott szabály próbája: `workspace:SetAttribute("Rule", 2)` a Play előtt (1–10, `nil` = véletlen).
Több játékos próbája egy gépen: Studio **Test** menü, helyi szerver 2–3 játékossal.

## Fejlesztés

- Hangolás: `src/shared/Config.luau`. Szabályok: `src/server/Rules.luau` (1–5) és `MoreRules.luau` (6–10).
- Csomagolás: `python3 tools/build_place.py`
- Bolt: a pénzért csak kinézet vehető (`src/shared/Items.luau`: tárgyak és árak). Két nap között és a toronyból nyílik.
- Mérés: közzététel után a Creator Dashboard > Analytics oldalon. A **Funnel** mutatja, meddig jutnak az új játékosok,
  az **Explore** lapon a `Day` esemény azt, melyik szabály hogyan ér véget (`src/server/Stats.luau`). Az adat egy nap alatt jelenik meg.
- Próba botokkal: `tools/sim/town.sh` (benne: menet közben érkezők, kilépők, videós linkek, akadozó internet)
- Összevetés a hivatalos Roblox-dokumentációval: `tools/check_api.py`
- Ikon és borítóképek: `tools/video/draft.mjs ... icon --still 0` (vagy `cover1`, `cover2`, `cover3`)
- Videók szövege: [VIDEOS.md](VIDEOS.md)
