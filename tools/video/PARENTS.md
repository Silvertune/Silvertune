# Ground Your Parents! – videók

Négy kész klip, álló képpel (1080×1920), felirattal, zenével és hangeffektekkel. Mesélő hang még nincs rajtuk.
A család és a ház a játékból való, de a felvétel **nem Robloxban készült**, hanem animáció. Ezt írd is oda a leírásba.

| Sorrend | Videó | Hossz | Leírás a feltöltéshez |
|---|---|---|---|
| 1. | `parents-1`: Mom, you're GROUNDED | 21 mp | she's 42 and she's grounded 😤 (animated trailer) #roblox #funny #parents |
| 2. | `parents-2`: Since when do we have that lamp? | 25 mp | check your lamps tonight 💡 (animated trailer) #roblox #funny #dad |
| 3. | `parents-3`: The report card | 25 mp | we don't talk about uncle bob 🦝 (animated trailer) #roblox #funny #family |
| 4. | `parents-4`: I'm the KID here | 23 mp | who's the adult in this house 😭 (animated trailer) #roblox #funny #parents |

A záróképen az áll, hogy „play it on Roblox", ezért **csak akkor töltsd fel őket, amikor a játék már nyilvános**.
Első komment: a videó végén lévő kérdés, például „What grade would YOUR parents get?"

## Újragyártás

A játék a `claude/ground-your-parents` ágon van; PAR annak a másolata, D a dumpok, K a kimenet mappája.

```sh
mkdir -p D/parents; (cd PAR && node tools/sim/run.mjs --game parents --players 6 --rich --days 5 --clumsy 0 --seed 4 --dump D/parents)
THREE=.../node_modules/three FONT=....woff2 node tools/video/draft.mjs D K p1
```

Mesélő hang: `python3 tools/video/voice.py K p1 p2 p3 p4`, utána újra a `draft.mjs`. A képek a hanghoz igazodnak.
