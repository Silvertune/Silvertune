# Feed the Giant Hamster! – videók

Négy kész klip, álló képpel (1080×1920), felirattal, zenével és hangeffektekkel. Mesélő hang még nincs rajtuk.
A figurák és a város a játékból valók, de a felvétel **nem Robloxban készült**, hanem animáció. Ezt írd is oda a leírásba.

| Sorrend | Videó | Hossz | Leírás a feltöltéshez |
|---|---|---|---|
| 1. | `hamster-1`: Day 1 / Day 100 | 22 mp | day 100 was a mistake 🐹 (animated trailer) #roblox #hamster #day100 |
| 2. | `hamster-4`: Six hamsters | 20 mp | which one are you feeding? 👇 (animated trailer) #roblox #hamster |
| 3. | `hamster-2`: Never let him get hungry | 21 mp | he said thank you 😭 (animated trailer) #roblox #funny #hamster |
| 4. | `hamster-3`: We sent him to space | 24 mp | he's in a better place (space) 🚀 (animated trailer) #roblox #hamster |

A záróképen az áll, hogy „play it on Roblox", ezért **csak akkor töltsd fel őket, amikor a játék már nyilvános**.
Első komment mindegyikhez: „What should he eat next?"

## Újragyártás

A hörcsögös játék a `claude/giant-hamster` ágon van; HAM annak a másolata, D a dumpok, K a kimenet mappája.

```sh
for n in 1 2 3 4 5 6; do mkdir -p D/h$n; (cd HAM && node tools/sim/run.mjs --game hamster --stage 8 --species $n --players 1 --until 8 --dump D/h$n); done
RIG=HAM/hamster/src/shared THREE=.../node_modules/three FONT=....woff2 node tools/video/draft.mjs D K h1
```

Mesélő hang: `python3 tools/video/voice.py K h1 h2 h3 h4`, utána újra a `draft.mjs`. A képek a hanghoz igazodnak.
