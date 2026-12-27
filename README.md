# Silvertune

> Ebben a repóban egy másik játék is van: a **Wrongwick** („In this town..."). Leírása: [town/README.md](town/README.md)
> A harmadik játék a **Feed the Giant Hamster!** Leírása: [hamster/README.md](hamster/README.md)

Rövid, anime hangulatú co-op horror Robloxra (1–4 játékos, kb. 10–15 perc).

Egy kedves lány, Lumi vendégül lát a házában. Teát főztök, megkeresitek a plüsseit,
felhúzod az ezüst zenedobozát. Lumi addig kedves, amíg szól a dallam. Amikor elhallgat,
ki kell jutnod a házból.

## Kipróbálás (telepítés nélkül)

1. Telepítsd a [Roblox Studiót](https://create.roblox.com/), és jelentkezz be.
2. Töltsd le a repóból a `Silvertune.rbxlx` fájlt, és nyisd meg Studióban.
3. Nyomd meg a **Play** gombot (F5).

A ház indításkor épül fel, ezért szerkesztő nézetben üres a pálya.

## Frissítés újraletöltés nélkül

Ha a pálya már nyitva van Studióban, a legfrissebb szkripteket egy paranccsal be lehet húzni.
Állítsd le a játékot, kattints alul a parancssorba (Command Bar), illeszd be ezt az egy sort, és nyomj Entert:

```lua
local h=game:GetService("HttpService") h.HttpEnabled=true loadstring(h:RequestAsync({Url="https://api.github.com/repos/Silvertune/Silvertune/contents/tools/studio_update.luau?ref=claude/eager-fermi-ru4zch",Headers={Accept="application/vnd.github.raw"}}).Body)()
```

Az Output ablakban a „Silvertune frissítve" sor jelzi, hogy sikerült. Legközelebb elég a parancssorban
a felfelé nyíl és az Enter. A pályát érdemes elmenteni (Ctrl+S), hogy a frissített állapot megmaradjon.

## Fejezetek

Indításkor a fejezetválasztó fogad: először csak az 1. fejezet nyitott, a többi a megelőző végigjátszásával
nyílik meg. A fejezetek egymás után jönnek, a 3. után újra a menü. Játék közben az M gomb (kétszer) visszavisz
a menübe. Több játékosnál a fejezetről szavazás dönt, kilépni pedig csak együtt lehet; ha valaki már
továbbjutott, a barátai vele tarthatnak.

**1. The Guest:** érkezés, teázás, plüssök, zenedoboz, majd üldözés és szökés. Az ajtó mögött
újra az előszoba vár, és egy plüss a te neveddel.

**2. The Voice in the Wall:** éjszaka ébredsz, egy hang szól a könyvespolc mögül. Lumi alvajáróként
járőrözik, és csak akkor üldöz, ha meglát. Három ezüst fogaskerék kell a zenedoboz megjavításához.

**3. The Last Note:** Theo kiszabadult, ő az igazi ellenfél. Égő gyertya közelében nem bánthat, de minden
gyertyával gyorsabb lesz. A fekete dobozt az ezüst mellé kell vinni, a végén pedig három befejezés közül
lehet választani (több játékosnál szavazással).

Üldözés közben a szekrényekbe el lehet bújni (E: be és ki), a kis zenedobozok pedig pár másodpercre
megnyugtatják Lumit. Ha elkap, nem halsz meg, csak visszakerülsz egy korábbi pontra.

**Ugrás egy fejezetre teszteléshez, a menü nélkül:** Play előtt a parancssorba (`1`, `2` vagy `3`; `nil` = újra menü):

```lua
workspace:SetAttribute("StartChapter", 3)
```

## Mentés

A játék a megnyitott fejezeteket és a látott befejezéseket menti, minden fejezet végén. Fejezet közben nincs
mentés. Csak **közzétett** játékban működik; Studióban ehhez a File > Experience Settings (régebben Game Settings) > Security alatt be kell
kapcsolni az „Enable Studio Access to API Services" lehetőséget. Enélkül a haladás a Stop gombig él.

## Mi hol van

| Fájl | Mire való |
|------|-----------|
| `src/shared/Config.luau` | Sebességek, időzítések, Lumi kinézete, hangok |
| `src/shared/Story.luau` | Az összes párbeszéd és felirat |
| `src/server/Chapter1.luau`, `Chapter2.luau`, `Chapter3.luau` | Egy-egy fejezet története lépésről lépésre |
| `src/server/Stage.luau` | Közös eszközök a fejezetekhez: fények, ajtók, üldözés, búvóhelyek |
| `src/server/Companion.luau` | Lumi: követés, járőrözés, üldözés, arc |
| `src/server/Main.server.luau` | Indítás és a fejezetek sorrendje |
| `src/server/MapBuilder.luau`, `Shapes.luau` | A ház, a bútorok és a kert; `Shapes` az építőelemek |
| `src/server/Outfit.luau` | Lumi és Theo kinézete, arckifejezések |
| `src/server/Menu.luau`, `Ballot.luau` | Fejezetválasztó és szavazás |
| `src/server/Progress.luau` | Mentés és betöltés |
| `src/client/Main.client.luau` | Képernyőn megjelenő felület és effektek |
| `src/client/Audio.client.luau` | Zenedoboz dallama, szívverés, lépések, hangeffektek |

## Ami még helykitöltő

- **Lumi kinézete:** apró dobozokból épített haj, arc és ruha. A `Config.luau`-ban megadhatók helyette katalógusbeli azonosítók (ekkor a `BuiltInLook` legyen `false`).
- **Hangok:** a Roblox beépített hangjaiból állnak össze; a `Config.luau` `Sounds` részében cserélhetők.
- **A ház:** egyszerű dobozokból álló bútorok.

## Szerkesztés után

Ha módosítasz a `src/` mappában, a pályafájlt így frissítheted:

```
python3 tools/build_place.py
```

Aki Rojo-t használ, annak a `default.project.json` ugyanezt a felépítést adja.

## Ellenőrzés Studio nélkül

```
tools/sim/all.sh
```

Egy szimulált Roblox-környezetben botok játsszák végig a fejezeteket (Node.js kell hozzá). Szól, ha
hibás a kód, elakad a történet, vagy egy tárgy nem elérhető. A látványt, a hangot és a valódi
Roblox-fizikát nem ellenőrzi.

### Képek Studio nélkül

`tools/sim/run.mjs --dump MAPPA` kimenti a jeleneteket, a `tools/sim/view.mjs` pedig képet rajzol belőlük
(three.js kell hozzá, a használat a fájl elején). A fények csak közelítik a Robloxét.
