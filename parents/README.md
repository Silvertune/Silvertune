# Ground Your Parents!

> "In this house, kids make the rules."

Többjátékos Roblox-játék: te vagy a gyerek, és neked kell megnevelni a rosszalkodó szüleidet.

## Hogyan megy egy nap? (kb. 2 és fél perc)

1. **Nappal**: anya és apa rosszalkodik (kanapén ugrál, sütit eszik, falra rajzol...). Menj oda, és válaszd ki a jó gombot a háromból.
   Jó gomb: csillag és pénz. Rossz gomb: hiszti.
2. **GROUNDED!**: aki sokadszor rosszalkodik, arra jön a nagy piros gomb. Összemegy, és duzzogva a szobájába trappol.
3. **Éjjel**: kiszöknek az ágyból. Ha közel érsz, lámpának tettetik magukat ("I am a lamp."). Küldd vissza őket!
4. **Bizonyítvány** a szülőkről, és plusz pénz a csillagokért.

A **SHOP**-ban: házimunka (pénzt termel), szebb ház (5 szint), Grandpa, Uncle Bob, Grandma, gyorsabb cipő, hangosabb hang.

18 féle rosszaság van. Hatot csak egy-egy családtag csinál: Grandpa robogóval versenyez, vagy a sütis dobozba teszi a fogsorát;
Uncle Bob a nappaliban grillezik, vagy hazahoz egy mosómedvét; Grandma arcokat csipked, vagy titokban cukorkát osztogat.
A cukorkától mindenki bepörög (**SUGAR RUSH**), és amíg tart, minden pénz duplán számít.

Mindig van egy kis **küldetés** a képernyő tetején, és minden nap jár egy **napi ajándék**, ami egymás utáni napokon egyre nagyobb.

Egy utcában hatan játszhatnak, mindenkinek saját háza van. A szomszédnak is lehet segíteni, elrontani viszont nem lehet a dolgát.

## Kipróbálás

1. Töltsd le a repó gyökeréből a `GroundYourParents.rbxlx` fájlt, és nyisd meg Roblox Studióban.
2. Nyomj **Play**t. Az utca csak ekkor épül fel.
3. Irányítás: séta, és a gombok a képernyőn (gépen az 1, 2, 3 billentyű is jó).

Frissítés később: nyomj Stopot, és futtasd ezt a parancssorban (**csak ebben a pályában**):

```lua
local h=game:GetService("HttpService") h.HttpEnabled=true loadstring(h:RequestAsync({Url="https://api.github.com/repos/Silvertune/Silvertune/contents/tools/studio_update.luau?ref=claude/ground-your-parents",Headers={Accept="application/vnd.github.raw"}}).Body)("GroundYourParents","claude/ground-your-parents")
```

A mentés csak közzétett játékban működik, Studióban minden indulás nulláról kezdődik.

## Közzététel

A lépések ugyanazok, mint a [Wrongwicknél](../town/PUBLISH.md), ezekkel az adatokkal:

- **Name**: `Ground Your Parents!`
- **Maximum Visitor Count**: **6** (ennyi ház van)
- **Description**:

  ```text
  In this house, KIDS make the rules!

  Mom is jumping on the couch. Dad is eating cookies before dinner. Pick the right punishment, collect stars, and when they do it AGAIN... they are GROUNDED!

  Catch them sneaking out of bed at night, give them a report card, upgrade your house and let Grandpa and Uncle Bob move in. Play alone or on a street with your friends.
  ```

Ikon és borítókép még nincs: a legjobb egy valódi képernyőkép a GROUNDED! pillanatról.

## 3 videóötlet

Felvételhez Play előtt a parancssorba: `workspace:SetAttribute("FilmMode", true)`. Ez eltünteti a feliratokat, az 1, 2, 3 billentyű viszont működik.

**1. Szerepcsere** (15 mp). Kép: anya a kanapén ugrál, odamész, GROUNDED!, összemegy és eltrappol.
> "In this house, kids make the rules. Mom jumped on the couch. Again. So I did what any good kid would do. Mom... you're GROUNDED."

**2. "I am a lamp"** (15 mp). Kép: éjszaka, apa lopakodik, megfordulsz, apa lámpaernyővel a fején áll.
> "It's midnight. My dad is supposed to be asleep. Wait... since when do we have that lamp? Dad. Go. To. Bed."

**3. A bizonyítvány** (20 mp). Kép: gyors vágás a rosszaságokból, a végén a bizonyítvány.
> "I gave my parents a report card. Mom: ate nine cookies before dinner. Dad: drew a horse on the wall. Uncle Bob... we don't talk about Uncle Bob. What grade would YOUR parents get?"

## Fejlesztés

- Hangolás és szövegek: `src/shared/Config.luau`, a bolt: `src/shared/Upgrades.luau`
- Új rosszaság: egy sor a `Config.Deeds` listában; új kellék a kézbe: `HOLDS` a `Figures.luau`-ban; küldetések: `src/server/Quests.luau`
- A szülők viselkedése: `src/server/Family.luau`, a mozdulataik: `src/client/Actors.client.luau`
- Kinézet: `src/server/Decor.luau` (bútorok, kert, utca), `Figures.luau` (a család), a fények a `Main.server.luau` `LOOKS` táblájában
- Csomagolás: `python3 tools/build_place.py GroundYourParents`
- Próba botokkal: `tools/sim/parents.sh`
