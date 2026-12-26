# Wrongwick közzététele, lépésről lépésre

A lépések a Roblox hivatalos leírását követik (2026. december). A menük neve angol, mert a felület is az.
Források: [közzététel](https://create.roblox.com/docs/production/publishing/publish-games-and-places),
[16 év alattiak](https://create.roblox.com/docs/production/publishing/kids-and-select),
[linkek](https://create.roblox.com/docs/production/promotion/share-links).

## Mi kell hozzá?

| Kinek szól | Mi kell |
|---|---|
| Csak neked és meghívott barátoknak | Életkor-ellenőrzés a meghíváshoz |
| 16 év felettieknek | Legalább 2 napos fiók, életkor-ellenőrzés, egy kérdés a tartalomról |
| Mindenkinek, 5 éves kortól | Mindez, és: igazolvány (18 év felett), kétlépcsős belépés, teljes tartalmi kérdőív, **1000 Robux** visszatéríthető díj *vagy* legalább 2 hónapja futó Plus/Premium előfizetés, és 100 külön játék 60 napon belül, aktív 16+ játékosoktól |

**Miért fontos ez a videóknak?** Az ilyen videókat sok 16 év alatti nézi, ők viszont az utolsó sor teljesüléséig
be sem tudnak lépni. Ezért előbb a játék menjen ki, gyűljön össze a 100 játék, és csak utána érdemes a videókat teljes erővel tolni.

## 1. Feltöltés (még senki más nem látja)

1. Nyisd meg a `Wrongwick.rbxlx` fájlt Studióban.
2. **File > Publish**. A megnyíló ablakban:
   - **Icon**: `town/art/icon.png`, **Thumbnail**: `town/art/cover1.jpg`, `cover2.jpg`, `cover3.jpg`
   - **Name**: `Wrongwick`
   - **Genre**: `Survival`, **Subgenre**: `Escape`
   - **Description** (másold be):

     ```text
     A quiet town with one new rule every day. Break it, and you're taken.

     Never stand still. No shadows after 8 PM. Everyone must smile. Never knock twice. One neighbour isn't human.

     Survive the day with your friends, watch out for the twist halfway through, and see how many days in a row you can last. Spooky multiplayer survival, new round every minute.
     ```
3. **Save**.
4. Játékosok száma: a [Creator Dashboard](https://create.roblox.com/dashboard/creations) oldalon válaszd ki a játékot, majd
   **Configurations > Places > (a pálya) > Access**, és a **Maximum Visitor Count** legyen **12**. Ekkora városba ennyien férnek el jól.

## 2. Próba élesben

Nyisd meg a játékot telefonon és gépen is, ugyanazzal a fiókkal, a Roblox alkalmazásból.

- [ ] Belépés után pár másodperccel elindul egy nap.
- [ ] Telefonon fekve és állva is minden felirat olvasható, a mosoly gomb elérhető.
- [ ] Kilépés és visszalépés után megmarad a pénz és a rekord. (Studióban ez közzététel előtt nem működik.)
- [ ] Hallatszanak a hangok.
- [ ] Egy barát a nap közepén is be tud szállni. Meghívás: **File > Invite early testers**, legfeljebb 10 barát.

## 3. Kiadás 16 év felettieknek

1. **File > Publish**, majd **Continue**.
2. A kérdés az, van-e a játékban korhatáros tartalom. A Wrongwickben nincs vér, fegyver vagy szerencsejáték, úgyhogy **No**, majd **Publish**.

## 4. Kiadás mindenkinek

1. Roblox-beállítások: **Account Info > Continue with ID**, és kapcsold be a kétlépcsős belépést.
2. Creator Dashboard, a játék: töltsd ki a **teljes** tartalmi kérdőívet, őszintén. A félelem kérdésnél ezek vannak a játékban:
   nem valósághű szörnyek, enyhe feszültség, baljós hangok, és amikor elvisznek valakit, elsötétül a kép, és egy alak áll mögötte.
   Vér, seb, torz arc nincs. A besorolást a Roblox adja; ehhez Minimal, Mild vagy Moderate kell.
3. A játéknál **Audience > Reach**: itt fizethető be az 1000 Robux.
4. **Publish Settings > Manage Audience**: itt látszik, hol tart a 100 játék.

## 5. Külön link minden videóhoz

Így aki a 3. videóról jön, annak a mosolygós szabály kerül sorra legkésőbb a következő egy-két napban (egy nap kb. egy perc),
te pedig látod, melyik videó hozta a játékosokat.

1. Creator Dashboard: **Creations > Share Links > Experience Links > Create link**.
2. Név: például `tiktok-smile`. Kapcsold be: **Use custom LaunchData**, és írd be a szabály számát:

| Videó | LaunchData |
|---|---|
| Never stand still | `1` |
| No shadows after 8 PM | `2` |
| Everyone must smile | `3` |
| Never knock twice | `4` |
| One neighbour isn't human | `5` |
| Nobody looks up | `6` |
| We count the neighbours | `7` |
| Always wave back | `8` |
| Every lie makes you smaller | `9` |
| A different house every day (fekete ajtó) | `10` |

3. **Generate link**, és ez a link megy a videó leírásába és a profilodba.

Aki a névre keres rá, azt üres szerveren a `src/shared/Config.luau` fájl `FirstRule` szabálya fogadja.
Szólj, ha egy videó befut, és átállítom arra.

## Frissítés később

1. Nyisd meg a **közzétett** pályát Studióban, és futtasd a [README](README.md) frissítő sorát.
2. Nyomj Playt, nézd meg, hogy elindul, majd Stop.
3. **File > Publish**. A már futó szervereken a régi változat megy tovább, az új belépők fokozatosan az újat kapják.

## Mielőtt kiteszed a borítóképeket

A figurák, a házak és a torony a játékból valók, de a szomszédok és a játékos alakja csak közelítés.
Ha élesben jól néz ki a játék, készíts pár valódi képernyőképet, és cseréld le rájuk, mert a Roblox pontos képeket kér.
