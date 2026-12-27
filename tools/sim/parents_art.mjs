// Ikon és borítóképek a Ground Your Parents! játékhoz, a játék saját házából és figuráiból összerakva.
//   node tools/sim/run.mjs --game parents --players 1 --rich --clumsy 0 --days 6 --seed 3 --dump MAPPA
//   THREE=.../node_modules/three node tools/sim/parents_art.mjs MAPPA MUNKAMAPPA [név]
// A gyerek figurája közelítés: élesben a játékos a saját Roblox-alakjával játszik.
import { readFileSync, writeFileSync, readdirSync, mkdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { createRequire } from "node:module";
const { chromium } = createRequire(process.env.PLAYWRIGHT ?? "/opt/node22/lib/node_modules/")("playwright");
const [, , dumps, work, only] = process.argv, OUT = new URL("../../parents/art/", import.meta.url).pathname; mkdirSync(work, { recursive: true });
const files = readdirSync(dumps).sort(), load = (part) => JSON.parse(readFileSync(`${dumps}/${files.find((f) => f.includes(part))}`, "utf8"));

// --- mátrixok: [x, y, z, r00..r22]
const rot = (a, m) => [m[3] * a[0] + m[4] * a[1] + m[5] * a[2], m[6] * a[0] + m[7] * a[1] + m[8] * a[2], m[9] * a[0] + m[10] * a[1] + m[11] * a[2]];
const mul = (a, b) => { const p = rot(b, a), r = []; for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) r.push([0, 1, 2].reduce((s, k) => s + a[3 + i * 3 + k] * b[3 + k * 3 + j], 0)); return [a[0] + p[0], a[1] + p[1], a[2] + p[2], ...r]; };
const inv = (m) => { const t = [0, 0, 0, m[3], m[6], m[9], m[4], m[7], m[10], m[5], m[8], m[11]], p = rot(m, t); return [-p[0], -p[1], -p[2], ...t.slice(3)]; };
const D = Math.PI / 180, at = (x, y, z, ax = 0, ay = 0, az = 0) => { const c = Math.cos, s = Math.sin, X = [0, 0, 0, 1, 0, 0, 0, c(ax * D), -s(ax * D), 0, s(ax * D), c(ax * D)], Y = [0, 0, 0, c(ay * D), 0, s(ay * D), 0, 1, 0, -s(ay * D), 0, c(ay * D)], Z = [0, 0, 0, c(az * D), -s(az * D), 0, s(az * D), c(az * D), 0, 0, 0, 1]; return mul([x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1], mul(Y, mul(X, Z))); };

// Egy szereplő kivéve a jelenetből: hely, irány, karok (előre emelés, oldalra), kedv, méret
function figure(scene, who, o) {
  const m = structuredClone(scene.map.kids.find((k) => k.n === "Actors").kids.find((k) => k.n === who + "1")); if (!m) throw new Error("nincs ilyen szereplő: " + who);
  m.kids = m.kids.filter((k) => k.CFrame && (o.hold !== false || k.n !== "Held")); const root = m.kids.find((k) => k.n === "HumanoidRootPart"), back = inv(root.CFrame), k = o.size ?? 1;
  const foot = Math.min(...m.kids.filter((p) => p.n === "Shoe").map((p) => mul(back, p.CFrame)[1] - p.Size[1] / 2)), order = {}, shoulders = {};
  for (const p of m.kids) { p.CFrame = mul(back, p.CFrame); const s = p.n.match(/^(Left|Right)UpperArm$/); if (s) shoulders[s[1]] = [p.CFrame[0], p.CFrame[1] + p.Size[1] * 0.4, p.CFrame[2]]; }
  const legs = {}; for (const p of m.kids) { const s = p.n.match(/^(Left|Right)UpperLeg$/); if (s) legs[s[1]] = [p.CFrame[0], p.CFrame[1] + p.Size[1] * 0.4, p.CFrame[2]]; }
  const world = at(o.x, (o.y ?? 0) - foot * k, o.z, o.lean ?? 0, o.turn ?? 0, o.tilt ?? 0);
  for (const p of m.kids) {
    let side = null, leg = null; if (/^(Sleeve|Forearm|Palm)$/.test(p.n)) { order[p.n] = (order[p.n] ?? 0) + 1; side = order[p.n] === 1 ? "Left" : "Right"; } else if (p.n === "Held" && !o.fixed) side = "Right"; else if (/^(Thigh|Shin|Shoe)$/.test(p.n)) { order[p.n] = (order[p.n] ?? 0) + 1; leg = order[p.n] === 1 ? "Left" : "Right"; }
    const bend = side ? o[side.toLowerCase()] : leg ? o[leg.toLowerCase() + "Leg"] : null, s = side ? shoulders[side] : legs[leg];
    if (bend) p.CFrame = mul(at(s[0], s[1], s[2], bend[0], 0, bend[1] ?? 0), mul(at(-s[0], -s[1], -s[2]), p.CFrame));
    if (o.mood && /^(Smile|Frown|Brow|Tear)$/.test(p.n)) p.Transparency = (p.n === "Smile") === (o.mood === "happy") ? 0 : 1;
    if (p.n === "Tongue" && o.mood === "sad") p.Transparency = 1;
    if (o.color?.[p.n]) p.Color = o.color[p.n]; if (o.drop?.includes(p.n)) p.Transparency = 1;
    p.CFrame = [p.CFrame[0] * k, p.CFrame[1] * k, p.CFrame[2] * k, ...p.CFrame.slice(3)]; p.Size = p.Size.map((v) => v * k); p.CFrame = mul(world, p.CFrame);
  }
  for (const p of m.kids) p.kids = p.kids.filter((q) => q.c !== "BillboardGui"); m.n = "Art"; return m;
}
const HAIR = [96, 58, 44], kid = (scene, o) => { const m = figure(scene, "Dad", { size: 0.74, hold: false, drop: ["Moustache", "Tie", "TieTip", "Knot", "Collar"], ...o, color: { Body: [255, 206, 66], Sleeve: [255, 206, 66], Forearm: [255, 214, 180], Hips: [66, 120, 214], Thigh: [66, 120, 214], Shin: [255, 214, 180], Shoe: [236, 74, 84], Hair: HAIR } });
  const head = m.kids.find((p) => p.n === "Face"); // nagyobb fej, hogy gyerek legyen
  const parts = m.kids.filter((p) => /^(Face|Hair|Eye|EyeWhite|Cheek|Nose|Smile|Frown|Brow|Tear|Tongue)$/.test(p.n)), c = head.CFrame, up = [c[4], c[7], c[10]], low = [0, 1, 2].map((i) => c[i] - up[i] * head.Size[1] * 0.4); for (const p of parts) { for (let i = 0; i < 3; i++) p.CFrame[i] = low[i] + (p.CFrame[i] - low[i]) * 1.35; p.Size = p.Size.map((v) => v * 1.35); } return m; };
const lampshade = (f) => { const h = f.kids.find((p) => p.n === "Face"); f.kids.push({ c: "Part", n: "Shade", Size: [2.3, 2.9, 2.9], Color: [255, 224, 140], Material: "Neon", Transparency: 0, CFrame: mul(h.CFrame, at(0, 0.75, 0, 0, 0, 90)), kids: [{ c: "SpecialMesh", MeshType: "Cylinder", kids: [] }] }); return f; };
const stage = (scene, people, clean) => { const s = structuredClone(scene); s.people = []; s.gui = null; s.map.kids = s.map.kids.filter((k) => k.n !== "Actors"); s.map.kids.push({ c: "Folder", n: "Actors", kids: people }); const sweep = (i) => { i.kids = i.kids.filter((k) => !clean?.includes(k.n)); i.kids.forEach(sweep); }; sweep(s.map);
  const blank = (i) => { if (i.Text === "Bot1's House") i.Text = "Kids' House"; i.kids.forEach(blank); }; blank(s.map); return s; };

const day = load("deed-tv"), night = load("-night"), racc = load("deed-raccoon"), grill = load("deed-grill"), draw = load("deed-draw"), candy = load("deed-candy"), scoot = load("deed-scooter"), sulk = load("sulk");
// A ház közepe (-50, -42), az utca +Z felé van; a figurák 180 fokos fordulattal néznek az utcára.
const POTS = ["Pot", "PotRim", "Leaf"]; // a kamera elől elvesszük a cserepes növényeket
const F = 180, scenes = {
  icon: { w: 1024, h: 1024, cam: "-50,5.6,-23.5>-50,4.9,-40", make: () => stage(day, [figure(day, "Mom", { x: -53.3, z: -33.5, turn: F + 14, mood: "sad", left: [150, -18], right: [150, 18] }), figure(day, "Dad", { x: -46.7, z: -33.5, turn: F - 14, mood: "sad", left: [150, -18], right: [150, 18] }), kid(day, { x: -50, z: -29.9, turn: F, mood: "happy", left: [0, -58], right: [0, 58] })]), text: [["GROUNDED!", 50, 88, 146, "#ff3344", -4]] },
  cover1: { w: 1920, h: 1080, cam: "-49.5,6.6,-25.2>-49.8,5.4,-42", make: () => stage(draw, [figure(day, "Dad", { x: -57.2, y: 2.6, z: -38, turn: F - 16, mood: "happy", left: [30, -120], right: [30, 120], leftLeg: [20, -24], rightLeg: [-10, 24], tilt: 7 }), figure(draw, "Mom", { hold: false, x: -39.5, z: -38.5, turn: 232, mood: "happy", right: [110, 0], left: [20, -30] }), kid(day, { x: -49.3, z: -34, turn: F + 12, mood: "happy", left: [20, -70], right: [96, 40] })], POTS), text: [["IN THIS HOUSE,", 50, 6.5, 74, "#fff", 0], ["KIDS MAKE THE RULES!", 50, 16.5, 128, "#ffd654", -2]] },
  cover2: { w: 1920, h: 1080, cam: "-50,5.8,-24.6>-50,5,-42", make: () => stage(night, [lampshade(figure(day, "Dad", { x: -45.6, z: -36, turn: F, mood: "happy", left: [0, -8], right: [0, 8] })), kid(day, { x: -53.4, z: -34.5, turn: F + 48, mood: "happy", left: [0, -40], right: [120, 12] })], POTS), text: [["WAIT... IS THAT", 30, 9, 84, "#fff", 0], ["DAD?!", 30, 21, 170, "#ffd654", -3], ["\u201cI am a lamp.\u201d", 84, 34, 66, "#fff", 4]] },
  cover3: { w: 1920, h: 1080, cam: "-50,6.4,-8>-50,5.2,-34", make: () => stage(day, [figure(scoot, "Grandpa", { fixed: true, x: -61, y: 0, z: -21.5, turn: F - 40, mood: "happy", left: [70, 0], right: [70, 0] }), figure(day, "Mom", { x: -55.6, z: -23, turn: F, mood: "sad", left: [0, -50], right: [0, 50] }), figure(day, "Dad", { x: -44.4, z: -23, turn: F, mood: "sad", left: [0, -50], right: [0, 50] }), figure(racc, "Uncle Bob", { x: -38.8, z: -22, turn: F + 6, mood: "happy", right: [0, 6], left: [30, 10] }), kid(day, { x: -50, z: -18.6, turn: F, mood: "happy", left: [0, -58], right: [0, 58] })], ["Extras"]), text: [["GROUND YOUR", 50, 9, 116, "#fff", -2], ["PARENTS!", 50, 23, 178, "#ff3344", -2]] },
};
const browser = await chromium.launch();
for (const [name, s] of Object.entries(scenes)) {
  if (only && only !== name) continue; writeFileSync(`${work}/${name}.json`, JSON.stringify(s.make()));
  execFileSync("node", [new URL("view.mjs", import.meta.url).pathname, `${work}/${name}.json`, work, `${name}=${s.cam}`], { env: { ...process.env, W: s.w, H: s.h } });
  const page = await browser.newPage({ viewport: { width: s.w, height: s.h } }), img = readFileSync(`${work}/${name}.png`).toString("base64");
  await page.setContent(`<body style="margin:0;width:${s.w}px;height:${s.h}px;overflow:hidden;background:url(data:image/png;base64,${img})">` + s.text.map(([t, x, y, size, c, r]) => `<div style="position:absolute;left:${x}%;top:${y}%;transform:translate(-50%,-50%) rotate(${r}deg);white-space:nowrap;font:900 ${size}px 'Arial Rounded MT Bold',Nunito,'Liberation Sans',Arial;color:${c};-webkit-text-stroke:${size * 0.2}px ${c === "#ff3344" ? "#fff" : "#342c42"};paint-order:stroke fill;filter:drop-shadow(0 ${size * 0.07}px 0 #342c42)">${t}</div>`).join(""));
  await page.screenshot(name === "icon" ? { path: `${OUT}icon.png` } : { path: `${OUT}${name}.jpg`, type: "jpeg", quality: 90 }); await page.close(); console.log("kész: " + name);
}
await browser.close();
