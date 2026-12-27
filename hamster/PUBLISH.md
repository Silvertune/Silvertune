# Feed the Giant Hamster! közzététele, lépésről lépésre

A lépések a Roblox hivatalos leírását követik (2026. december). A menük neve angol, mert a felület is az.
Források: [közzététel](https://create.roblox.com/docs/production/publishing/publish-games-and-places),
[16 év alattiak](https://create.roblox.com/docs/production/publishing/kids-and-select),
[tartalmi besorolás](https://create.roblox.com/docs/production/promotion/content-ratings).

## Röviden: ki mikor játszhat vele?

| Kinek szól | Mi kell |
|---|---|
| Neked és legfeljebb 10 meghívott barátnak | Feltöltés és életkor-ellenőrzés |
| 16 év felettieknek | Legalább 2 napos fiók, életkor-ellenőrzés, egy kérdés a tartalomról |
| Mindenkinek, a kisebbeknek is | Mindez, és: igazolt életkor, kétlépcsős belépés, teljes tartalmi kérdőív, legalább 2 hónapja futó Plus/Premium előfizetés *vagy* egyszeri, visszatéríthető díj, és 60 napon belül 100 külön játék aktív, 16 év feletti játékosoktól |

**Fontos:** ez a játék főleg a kisebbeknek szól, ők viszont csak az utolsó sor után léphetnek be.
Addig a videókat 16 év felettieknek érdemes célozni.

## 0. Próba Studióban (ezt ne hagyd ki)

A játék eddig csak szimulátorban futott, ezért közzététel előtt nézd meg élőben.

1. Töltsd le a `GiantHamster.rbxlx` fájlt a [`claude/giant-hamster` ágról](https://github.com/Silvertune/Silvertune/blob/claude/giant-hamster/GiantHamster.rbxlx),
   nyisd meg Roblox Studióban, és nyomj **Play**t.
2. Nézd végig ezeket:
   - [ ] Pár másodpercen belül felépül a város, középen a kis hörcsöggel.
   - [ ] Ha átfutsz a magokon, a hátadra kerülnek.
   - [ ] A hörcsöghöz érve magától a szájába repül az étel, ő rág és nő, te pénzt kapsz.
   - [ ] A **SHOP** gombnál tudsz fejlesztést venni.
   - [ ] Nagyjából egy perc múlva kinyílik a répaföld (Carrot Farm).
3. Nézd meg óriásként is. **Stop** után írd a parancssorba, majd nyomj újra Playt:

   ```lua
   workspace:SetAttribute("StartStage", 8)
   ```

   - [ ] A hörcsög magasabb a házaknál, és a lába körül is lehet közlekedni.
   - [ ] Néha ásít, büfög vagy gurul, és a gurulás elől el lehet ugrani.
4. **Feltöltés előtt állítsd vissza**, különben mindenki óriás hörcsöggel kezd:

   ```lua
   workspace:SetAttribute("StartStage", nil)
   ```
5. Ha az **Output** ablakban piros szöveg van, másold be nekem, mielőtt továbbmész.

## 1. Feltöltés (még senki más nem látja)

1. **File > Publish**. A megnyíló ablakban:
   - **Icon**: `hamster/art/icon.png`
   - **Thumbnail**: `hamster/art/cover1.jpg` legyen az első, utána `cover3.jpg`, `cover2.jpg`
   - **Name**: `Feed the Giant Hamster!`
   - **Genre**: `Simulation`, **Subgenre**: `Incremental Simulator`
   - **Description** (másold be):

     ```text
     Feed the hamster. He never stops growing!

     Grab snacks, toss them into his mouth and watch him grow from the size of a kitten to the size of a MOUNTAIN. When he can't get any bigger... launch him into space!

     - Unlock carrots, cheese, pizza and donuts
     - Jump away when he starts to roll, and hold on when he yawns
     - Upgrade your backpack, your speed and your hamster helpers
     - Collect 6 giant hamsters: golden, strawberry, rainbow, robot and galaxy
     - Play solo or feed him together with your friends

     A cute pet simulator where everyone shares one very hungry hamster. How big will yours get?
     ```
2. **Save**.
3. Játékosok száma: a [Creator Dashboard](https://create.roblox.com/dashboard/creations) oldalon válaszd ki a játékot, majd
   **Configurations > Places > (a pálya) > Access**, és a **Maximum Visitor Count** legyen **12**.

## 2. Próba élesben

Nyisd meg a játékot telefonon és gépen is, a Roblox alkalmazásból.

- [ ] Telefonon nem akadozik, akkor sem, amikor a hörcsög már nagy.
- [ ] Állva és fekve is minden felirat olvasható, és a gombok elérhetők.
- [ ] Hallatszanak a hangok.
- [ ] Kilépés és visszalépés után megmarad a pénz, a fejlesztés és a hörcsög mérete. (Studióban ez közzététel előtt nem működik.)
- [ ] Egy barát is be tud szállni, és ugyanazt a hörcsögöt eteti. Meghívás: **File > Publish**, majd **Invite**.

## 3. Kiadás 16 év felettieknek

1. **File > Publish**, majd **Continue**.
2. A kérdés az, van-e a játékban korhatáros tartalom. Nincs, úgyhogy **No**, majd **Publish**.

Innentől fel lehet tölteni a videókat is: `tools/video/HAMSTER.md`.

## 4. Kiadás mindenkinek

1. Roblox-beállítások: igazold a korodat, és kapcsold be a kétlépcsős belépést.
2. Creator Dashboard, a játék: töltsd ki a **teljes** tartalmi kérdőívet, őszintén. Ami segít a válaszokban:
   - Típus: **Game**.
   - Erőszak, vér, ijesztgetés, szerencsejáték, alkohol, romantika, csúnya beszéd: **nincs**. A guruló hörcsög csak arrébb lök, senki nem sérül meg.
   - Humor: a hörcsög nagyot **büfög**. Ha a kérdőív rákérdez az ilyen poénokra, ezt jelöld be.
   - Tudnak-e a játékosok beszélgetni egymással: **igen**, mert a Roblox beépített csevegője működik. Van-e moderálás: **igen**, a Robloxé.
   - Vásárlás valódi pénzért (Robux): **nincs**. A boltban csak játékpénz van.

   A besorolást a Roblox adja a válaszaidból.
3. A díjat vagy az előfizetést és a 100 játék állását itt látod: **Publish Settings > Manage Audience**.

## Frissítés később

1. Nyisd meg a **közzétett** pályát Studióban, és futtasd a
   [README](https://github.com/Silvertune/Silvertune/blob/claude/giant-hamster/hamster/README.md) frissítő sorát.
2. Nyomj Playt, nézd meg, hogy elindul, majd Stop.
3. **File > Publish**. A már futó szervereken a régi változat megy tovább, az új belépők fokozatosan az újat kapják.

## A képekről

Az ikon és a borítók a játék saját városából és hörcsögeiből készültek, de a pózok beállítottak, a fények szebbek, és a gyerekek
csak példák: élesben mindenki a saját Roblox-alakjával játszik. A `cover2` egyszerre mutatja a hat hörcsögöt, a játékban
ezek egymás után jönnek. A Roblox azt kéri, hogy a képek a valódi játékot mutassák, ezért ha élesben más a látvány,
cseréld le őket valódi képernyőképekre.

Újragyártás: `tools/video/draft.mjs ... hicon --still 0.5` (vagy `hcover1`, `hcover2`, `hcover3`).
