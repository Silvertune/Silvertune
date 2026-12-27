// Videóvázlatot készít a forgatókönyvekből (town/VIDEOS.md) a város saját modelljeivel, Roblox nélkül.
//   THREE=.../node_modules/three FONT=....woff2 node tools/video/draft.mjs DUMPOK KIMENET szám [--still mp,mp]
// A DUMPOK mappában d1, d2, d3, d5 almappa kell: node tools/sim/run.mjs --game town --rule N --dump ...
import { existsSync, readFileSync, readdirSync, writeFileSync, mkdirSync } from "node:fs";
import { createServer } from "node:http";
import { createRequire } from "node:module";
import { spawn, execFileSync } from "node:child_process";
import { SHOTS as TOWN } from "./shots.mjs";
import { HU } from "./hu.mjs";
import * as hamster from "./hamster-shots.mjs";
import * as parents from "./parents-shots.mjs";
const GAMES = { h: { ...hamster, name: "hamster" }, p: { ...parents, name: "parents" } }, SHOTS = { ...TOWN, ...hamster.SHOTS, ...parents.SHOTS };
const { chromium } = createRequire(process.env.PLAYWRIGHT ?? "/opt/node22/lib/node_modules/")("playwright");
const [, , dumps, out, number] = process.argv; mkdirSync(out, { recursive: true });
// h1..h4: a hörcsögös játék videói; ehhez RIG=.../hamster/src/shared és a DUMPOK mappában h1..h6 kell (hamster --stage 8 --species N --dump).
// p1..p4: Ground Your Parents!; ehhez a DUMPOK/parents mappa kell (parents --players 6 --rich --days 5 --clumsy 0 --seed 4 --dump).
// szám helyett "icon", "cover1".."cover3": az ikon és a borítóképek (--still 0); a hörcsögös játéknál "hicon", "hcover1".."hcover3" (--still 0.5)
// 6..10, 15..19: csatornaépítő történetek; HU=1 esetén magyar felirattal is. "avatarhu", "avataren", "bannerhu", "banneren": a csatornák képei (--still 0.5).
const FPS = 24, [W, H] = SHOTS[number][0].frame ?? [1080, 1920], RES = Number(process.env.RES ?? .75), stills = process.argv[5] === "--still" ? process.argv[6].split(",").map(Number) : null;
const load = (d, part) => JSON.parse(readFileSync(`${dumps}/${d}/${readdirSync(`${dumps}/${d}`).filter((f) => f.includes(part)).sort()[0]}`));
const pet = /^[a-z](\d|icon|cover)/.test(number) && GAMES[number[0]];
function townProps() {
  const day = load("d1", "still10"), actors = (s) => s.map.kids.find((k) => k.n === "Actors").kids.filter((k) => k.c === "Model");
  // Az emberek színei a játékból jönnek (bőr, ruha, haj); a mesélő (N1) sárga esőkabátot kap, hogy mindig felismerhető legyen.
  const dolls = { N1: [0xf4d0b2, 0xf0ae24, 0x54362a] }, giants = {}; actors(load("d5", "human10")).forEach((m, i) => { const c = (n) => m.kids.find((k) => k.n === n).Color; dolls[i ? "N" + (i + 1) : "N10"] = [c("Head"), c("UpperTorso"), c("Hair")]; }); dolls.N3[1] = 0x2f8f8a; dolls.N11 = dolls.N1; // N11: a mesélő hasonmása
  giants.Warden = actors(load("d2", "pm10")).find((m) => m.n === "Warden"); giants.Smiler = actors(load("d3", "smile10")).find((m) => m.n === "Smiler");
  day.map.kids = day.map.kids.filter((k) => k.n !== "Actors");
  const RULES = ["NEVER STAND STILL", "NO SHADOWS AFTER 8 PM", "EVERYONE MUST SMILE", "NEVER KNOCK TWICE", "ONE NEIGHBOUR ISN'T HUMAN"];
  for (const b of day.map.kids.filter((k) => k.n === "RuleBoard")) b.kids[0].kids[0].Text = SHOTS[number][0].board ?? RULES[number - 1] ?? (HU[number] ? "WELCOME" : "WELCOME TO WRONGWICK") ; // a csatornaépítő videókban nincs ott a játék neve
  return { map: day.map, dolls, giants };
}
const scene = pet ? pet.props(load, process.env.RIG) : townProps();

// Ha van narráció (voice.py), minden képnél a hozzá tartozó mondat szól; ha nem fér bele, a kép lassul, és tovább tart.
const words = existsSync(`${out}/voice-${number}.json`) ? JSON.parse(readFileSync(`${out}/voice-${number}.json`)) : [], LEAD = .2;
const shots = SHOTS[number]; let start = 0; const timeline = shots.map((s, n) => { const own = words.filter((q) => q[0] === n), r = { s, from: start, d: s.d }; if (own.length) { const cut = [own[0][2], own.at(-1)[3]]; r.d = Math.max(s.d, cut[1] - cut[0] + LEAD + .3); r.voice = cut; r.words = own.map((q) => q[2] - cut[0] + LEAD); } start += r.d; return r; }); const total = start;
// A felirat szakaszokra bontva jelenik meg, a hosszukkal arányos ideig.
// HU=1: ugyanabból a rendereléshez magyar feliratos változat is készül (hu.mjs), "-hu" végű fájlba.
const hu = process.env.HU && HU[number]; if (hu && hu.length !== shots.length) throw new Error("A hu.mjs és a shots.mjs képeinek száma eltér");
function caption(caps, t, d) { const len = caps.reduce((a, c) => a + c.length + 8, 0); let u = 0; for (const c of caps) { const part = (c.length + 8) / len * d; if (t < u + part + 1e-6) return { cap: c, capAge: t - u }; u += part; } return {}; }
function look(time) {
  const { s, from, d, words: spoken } = timeline.findLast((e) => time >= e.from - 1e-6), real = time - from, t = real * s.d / d, k = t / s.d; const l = { mood: pet ? "bright" : "day", lamps: "all", put: [], ...s, ...(s.at?.(t, k) ?? {}) }; delete l.at;
  if (hu) l.alt = { word: -1, ...caption(hu[shots.indexOf(s)], t, s.d) }; if (typeof s.cam === "function") l.cam = s.cam(t, k); if (typeof s.put === "function") l.put = s.put(t, k);
  const caps = [s.say ?? []].flat(), len = caps.reduce((a, c) => a + c.length + 8, 0); let u = 0; let first = 0; if (spoken) { const n = Math.max(0, spoken.findLastIndex((q) => real >= q)); for (const c of caps) { const many = c.split(" ").length; if (n < first + many) return Object.assign(l, { cap: c, capAge: first ? real - spoken[first] : real, word: real < spoken[0] ? -1 : n - first }); first += many; } } for (const c of caps) { const part = (c.length + 8) / len * s.d; if (t < u + part + 1e-6) { l.cap = c; l.capAge = t - u; break; } u += part; } return l;
}
const stage = pet ? `/${pet.name}-stage.js` : "/sets.js", three = process.env.THREE, font = readFileSync(process.env.FONT).toString("base64"), files = Object.fromEntries(["stage.js", "sets.js", "toys.js", "hamster-stage.js", "parents-stage.js"].map((f) => ["/" + f, new URL(f, import.meta.url).pathname]));
const ext = process.env.FONT.replace("fredoka-latin-700", "fredoka-latin-ext-700"), wide = existsSync(ext) && ext !== process.env.FONT ? `@font-face{font-family:Fredoka;font-weight:700;unicode-range:U+0100-02FF;src:url(data:font/woff2;base64,${readFileSync(ext).toString("base64")})}` : "";
const html = `<style>${wide}@font-face{font-family:Fredoka;font-weight:700;src:url(data:font/woff2;base64,${font})}body{margin:0;font-family:Fredoka;font-weight:700}</style>x<script type="importmap">{"imports":{"three":"/build/three.module.js","three/addons/":"/examples/jsm/"}}</script><script type="module">await document.fonts.load("700 40px Fredoka"); await document.fonts.load("700 40px Fredoka", "őű"); await import("${stage}"); window.ready = true;</script>`;
const server = createServer((q, r) => { r.setHeader("content-type", q.url === "/" ? "text/html" : "text/javascript"); r.end(q.url === "/" ? html : readFileSync(files[q.url] ?? three + q.url)); }); await new Promise((r) => server.listen(0, r));
const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] }), page = await browser.newPage({ viewport: { width: 400, height: 400 } }), fail = (e) => { console.log("HIBA: " + e); process.exit(1); }; page.on("pageerror", (e) => fail(e.message)); page.on("console", (m) => m.type() === "error" && !/404/.test(m.text()) && fail(m.text().slice(0, 1500)));
await page.goto(`http://localhost:${server.address().port}/`); await page.waitForFunction(() => window.ready); await page.evaluate((a) => window.stage(a), { ...scene, size: [W, H], res: SHOTS[number][0].frame ? 1 : RES });
const shoot = async (t) => [await page.evaluate(([l, t]) => window.frame(l, 0, t), [look(t), t])].flat().map((q) => Buffer.from(q.split(",")[1], "base64"));
if (stills) for (const t of stills) (await shoot(t)).forEach((b, n) => writeFileSync(`${out}/${number}${n ? "hu" : ""}-${String(t).padStart(4, "0")}.jpg`, b));
else {
  writeFileSync(`${out}/${number}.json`, JSON.stringify({ total, music: pet ? "happy" : "dark", cuts: timeline.map((e) => e.from), sfx: timeline.flatMap(({ s, from, d }) => (s.sfx ?? []).map(([t, n]) => [from + t * d / s.d, n])), voice: timeline.filter((e) => e.voice).map((e) => [e.from + LEAD, ...e.voice]), file: `${out}/voice-${number}.mp3` }));
  execFileSync("python3", [new URL("sound.py", import.meta.url).pathname, `${out}/${number}.json`, `${out}/${number}.wav`]);
  const film = (end) => spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", FPS, "-c:v", "mjpeg", "-i", "-", "-i", `${out}/${number}.wav`, "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-preset", "fast", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", `${out}/${pet ? pet.name + "-" + number.slice(1) : ((number > 5 && number < 11) || number > 14 ? "town-" : "wrongwick-") + number}${end}.mp4`], { stdio: ["pipe", "inherit", "inherit"] });
  const films = (hu ? ["", "-hu"] : [""]).map(film);
  const t0 = Date.now(); for (let f = 0; f < total * FPS; f++) for (const [n, b] of (await shoot(f / FPS)).entries()) if (!films[n].stdin.write(b)) await new Promise((r) => films[n].stdin.once("drain", r));
  await Promise.all(films.map((ff) => { ff.stdin.end(); return new Promise((r) => ff.on("close", r)); })); console.log(`${number}. videó: ${total} mp, ${((Date.now() - t0) / 1000).toFixed(0)} mp alatt`);
}
await browser.close(); server.close();
