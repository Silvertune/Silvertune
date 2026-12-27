# Feed the Giant Hamster!

*„Feed the hamster. He never stops growing."* Vidám, többjátékos Roblox-játék: a tér közepén ül egy hörcsög,
akit mindenki közösen etet. Cicaként kezdi, a végén magasabb a házaknál, és elrepül az űrbe.

## Kipróbálás

1. Töltsd le a repó gyökeréből a `GiantHamster.rbxlx` fájlt, és nyisd meg Roblox Studióban.
2. Nyomj **Play**t (F5). A város csak ekkor épül fel, szerkesztés közben üres a pálya.
3. Fuss át a magokon, aztán menj a hörcsöghöz: magától bedobod neki az ételt. A pénzt a **SHOP** gombnál költheted el.

Több játékos egy gépen: Studio **Test** menü, helyi szerver 2–3 játékossal.

**Frissítés később** (Stop után, a parancssorban; csak ebben a pályában futtasd):

```lua
local h=game:GetService("HttpService") h.HttpEnabled=true loadstring(h:RequestAsync({Url="https://api.github.com/repos/Silvertune/Silvertune/contents/tools/studio_update.luau?ref=claude/giant-hamster",Headers={Accept="application/vnd.github.raw"}}).Body)("GiantHamster","claude/giant-hamster")
```

**Ugrás előre próbához vagy videóhoz** (Play *előtt*, a parancssorban; visszaállítás: `nil`):

```lua
workspace:SetAttribute("StartStage", 8)     -- méret: 1 (cica) ... 8 (hegy)
workspace:SetAttribute("StartSpecies", 4)   -- 1 sima, 2 arany, 3 epres, 4 szivárvány, 5 robot, 6 galaxis
workspace:SetAttribute("StartDay", 100)     -- hányadik nap
workspace:SetAttribute("NextEvent", "Roll") -- mindig ez történjen: Roll, Yawn, Burp vagy Craving
workspace:SetAttribute("FilmMode", true)    -- nincs felirat a képernyőn
workspace:SetAttribute("HideTag", true)     -- a hörcsög feletti tábla is eltűnik
```

## Mi van benne?

| Méret | Mi nyílik meg |
|---|---|
| 1. Kitten | Seed Meadow (magok) |
| 2. Dog | Carrot Farm; büfög, és arany mogyorók szóródnak szét |
| 3. Cow | Cheese Corner; ásít, és elfújja az embereket |
| 4. Elephant | megtanul gurulni: el kell ugrani előle, a kitérésért pénz jár |
| 5. Dinosaur | Pizza Place |
| 6. House | magasabb a házaknál |
| 7. Castle | Donut Hill |
| 8. Mountain | utolsó lakoma, aztán irány az űr |

- **Kívánság:** néha egy bizonyos ételt kér, az háromszoros pénzt ér. Ha fél percig senki nem eteti, éhes lesz, és minden falat duplán számít.
- **Fejlesztések:** nagyobb hátizsák, gyorsaság, finomabb szósz (több pénz), ételmágnes, kis hörcsög segítők.
- **Kilövés:** aki legalább 10 falatot adott, **csillagot** kap: +50% pénz, örökre. Jön a következő, különlegesebb hörcsög.

**Mi közös, és mi a tiéd?** Közös a hörcsög, az étel és a megnyílt környék. A tiéd a pénz, a hátizsák, a fejlesztések
és a csillagok; ezeket a kilövés sem veszi el. Aki egyedül lép egy üres szerverre, ott folytatja, ahol a hörcsöge tartott.
Aki másokhoz lép be, azonnal a legjobb megnyílt ételből gyűjthet.

**Mentés:** csak közzétett játékban működik.

## Tempó (botokkal mérve)

| | Tempós játékos, egyedül | Sokat bámészkodó, egyedül | Négyen |
|---|---|---|---|
| Első fejlesztés | 7 mp | 36 mp | 10–15 mp |
| Répaföld (2. méret) | 0:42 | 0:45 | 0:12 |
| Pizza (5. méret) | 3:18 | 6:30 | 2:24 |
| Első kilövés | 11:45 (76. nap) | 17:36 (112. nap) | 8:52 (59. nap) |

Az idők perc:másodpercben. A második hörcsög nagyjából 7–8 perc. A botok nem olvasnak és nem tévednek el, egy igazi gyerek ennél lassabb lesz. Hangolás: `src/shared/Config.luau`.

## Pénzes ötletek későbbre (most nincs a játékban valódi pénzes vásárlás)

- Dupla pénz vagy óriás hátizsák (egyszer megvehető *Game Pass*).
- „Óriáslakoma": mindenkinek 30 másodperc dupla növekedés, a vevő nevével kiírva (újra megvehető). Az egész szervernek jó, ezért szívesen veszik.
- Kalapok és színek a hörcsögnek és a kis segítőknek.
- Ingyenes jutalom a visszatérőknek (napi ajándék) előbb jöjjön, mint bármi fizetős.

## Közzététel

Ugyanúgy megy, mint a Wrongwicknél, lépésről lépésre: [town/PUBLISH.md](../town/PUBLISH.md). Ami itt más:

- Név: `Feed the Giant Hamster!`, legfeljebb **12** játékos.
- Leírás:

  ```text
  Feed the hamster. He never stops growing!

  Grab snacks, toss them into his mouth and watch him grow from a kitten to a mountain. Unlock farms, cheese and pizza, dodge him when he rolls, and launch him into space for a golden one. Play solo or with friends!
  ```
- A tartalmi kérdőívben nincs mit bejelölni: nincs erőszak, ijesztgetés vagy szerencsejáték.
- Ikon és borítókép még nincs. A legjobb egy valódi képernyőkép: óriás hörcsög, mellette egy pici játékos.

## Fejlesztőknek

- Csomagolás: `python3 tools/build_place.py GiantHamster`. Botok: `tools/sim/hamster.sh`, egy futás: `node tools/sim/run.mjs --game hamster --players 4 --verbose`.
- `src/server/Main.server.luau` a játék menete, `Map.luau` a pálya, `Field.luau` az ételek, `Save.luau` a mentés;
  `src/shared/Rig.luau` a hörcsög teste, `FoodLook.luau` az ételek; `src/client/Hamster.client.luau` a mozgása.
- Videók szövege: [VIDEOS.md](VIDEOS.md)
