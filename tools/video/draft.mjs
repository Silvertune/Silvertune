// Videóvázlatot készít a forgatókönyvekből (town/VIDEOS.md) a város saját modelljeivel, Roblox nélkül.
//   THREE=.../node_modules/three FONT=....woff2 node tools/video/draft.mjs DUMPOK KIMENET szám [--still mp,mp]
// A DUMPOK mappában d1, d2, d3, d5 almappa kell: node tools/sim/run.mjs --game town --rule N --dump ...
import { readFileSync, readdirSync, writeFileSync, mkdirSync } from "node:fs";
import { createServer } from "node:http";
import { createRequire } from "node:module";
import { spawn, execFileSync } from "node:child_process";
import { SHOTS } from "./shots.mjs";
const { chromium } = createRequire(process.env.PLAYWRIGHT ?? "/opt/node22/lib/node_modules/")("playwright");
const [, , dumps, out, number] = process.argv; mkdirSync(out, { recursive: true });
// szám helyett "icon", "cover1".."cover3": az ikon és a borítóképek (--still 0)
const FPS = 24, [W, H] = SHOTS[number][0].frame ?? [720, 1280], stills = process.argv[5] === "--still" ? process.argv[6].split(",").map(Number) : null;
const load = (d, part) => JSON.parse(readFileSync(`${dumps}/${d}/${readdirSync(`${dumps}/${d}`).filter((f) => f.includes(part)).sort()[0]}`));
const day = load("d1", "still10"), actors = (s) => s.map.kids.find((k) => k.n === "Actors").kids.filter((k) => k.c === "Model");
const cast = {}; actors(load("d5", "human10")).forEach((m, i) => { cast["N" + (i + 1)] = m; });
cast.Warden = actors(load("d2", "pm10")).find((m) => m.n === "Warden"); cast.Smiler = actors(load("d3", "smile10")).find((m) => m.n === "Smiler");
day.map.kids = day.map.kids.filter((k) => k.n !== "Actors");
const RULES = ["NEVER STAND STILL", "NO SHADOWS AFTER 8 PM", "EVERYONE MUST SMILE", "NEVER KNOCK TWICE", "ONE NEIGHBOUR ISN'T HUMAN"];
for (const b of day.map.kids.filter((k) => k.n === "RuleBoard")) b.kids[0].kids[0].Text = SHOTS[number][0].board ?? RULES[number - 1] ?? "WELCOME TO WRONGWICK";

function setup({ map, cast, W, H }) {
  const T = window.T, col = (a) => new T.Color().setRGB(a[0] / 255, a[1] / 255, a[2] / 255, T.SRGBColorSpace);
  const gl = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); gl.setSize(W, H); gl.shadowMap.enabled = true; gl.shadowMap.type = T.PCFSoftShadowMap;
  const world = new T.Scene(), cam = new T.PerspectiveCamera(60, W / H, .1, 500), mat4 = (c) => new T.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);
  const wedge = (() => { const s = new T.Shape([[-.5, -.5], [.5, -.5], [.5, .5]].map((p) => new T.Vector2(...p))), g = new T.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false }); g.translate(0, 0, -.5); g.rotateY(-Math.PI / 2); return g; })();
  const G = { box: new T.BoxGeometry(), ball: new T.SphereGeometry(.5, 20, 14), cyl: new T.CylinderGeometry(.5, .5, 1, 24).rotateZ(Math.PI / 2), wedge };
  const shape = (i) => { const mesh = i.kids.find((k) => k.c === "SpecialMesh"); let s = i.Size, g = i.c === "WedgePart" ? "wedge" : i.Shape === "Cylinder" ? "cyl" : "box"; if (g === "cyl") { const d = Math.min(s[1], s[2]); s = [s[0], d, d]; } if (mesh) g = { Sphere: "ball", Cylinder: "cyl" }[mesh.MeshType]; return [g, s]; };
  // Álló elemek: formánként egyetlen rajzolás
  const heaps = {}, lamps = {}, doors = {}, signs = [];
  (function add(i, up, house) {
    if (/^House\d/.test(i.n)) house = i.n; if (/^Lamp\d/.test(i.n)) { const b = i.kids.find((k) => k.n === "Bulb"); lamps[i.n] = { at: b.CFrame.slice(0, 3) }; }
    if (i.c === "SurfaceGui") { const t = i.kids.find((k) => k.Text); if (t) signs.push([up, t]); return; }
    if (i.CFrame && i.Transparency < 1) {
      const [g, s] = shape(i), m = mat4(i.CFrame).multiply(new T.Matrix4().makeScale(...s)), neon = i.Material === "Neon";
      if (["Bulb", "Door", "DoorPanel", "Mailbox"].includes(i.n)) { const o = new T.Mesh(G[g], neon ? new T.MeshBasicMaterial({ color: col(i.Color) }) : new T.MeshLambertMaterial({ color: col(i.Color) })); o.matrix = m; o.matrixAutoUpdate = false; world.add(o); if (i.n === "Bulb") Object.values(lamps).at(-1).bulb = o; else (doors[house] ??= []).push(o); }
      else (heaps[g + neon + !!i.CastShadow] ??= []).push([m, col(i.Color), g, neon, i.CastShadow]);
    } i.kids.forEach((k) => add(k, i.CFrame ? i : up, house));
  })(map);
  for (const l of Object.values(heaps)) { const [, , g, neon, shadow] = l[0], o = new T.InstancedMesh(G[g], neon ? new T.MeshBasicMaterial() : new T.MeshLambertMaterial(), l.length); l.forEach(([m, c], n) => { o.setMatrixAt(n, m); o.setColorAt(n, c); }); o.castShadow = shadow && !neon; o.receiveShadow = !neon; o.frustumCulled = false; world.add(o); }
  for (const [up, t] of signs) { const [w, h] = up.Size, c = document.createElement("canvas"); c.width = w * 40; c.height = h * 40; const x = c.getContext("2d"); x.font = `700 ${t.TextSize}px Fredoka`; x.fillStyle = "#f0eae2"; x.textAlign = "center"; x.textBaseline = "middle"; const words = t.Text.split(" "), rows = [""]; for (const q of words) { const n = (rows.at(-1) + " " + q).trim(); if (x.measureText(n).width > c.width * .94) rows.push(q); else rows[rows.length - 1] = n; } rows.forEach((r, n) => x.fillText(r, c.width / 2, c.height / 2 + (n - (rows.length - 1) / 2) * t.TextSize)); const o = new T.Mesh(new T.PlaneGeometry(w, h).rotateY(Math.PI), new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), transparent: true })); o.matrix = mat4(up.CFrame).multiply(new T.Matrix4().makeTranslation(0, 0, -up.Size[2] / 2 - .03)); o.matrixAutoUpdate = false; world.add(o); }
  // Szereplők: a gyökérhez képest tárolt darabok, a végtagok külön csoportban lendülnek
  const people = {};
  for (const [name, m] of Object.entries(cast)) {
    const root = m.kids.find((k) => k.n === "HumanoidRootPart"), inv = mat4(root.CFrame).invert(), body = new T.Group(), joints = {}, tall = !m.kids.some((k) => k.n === "LeftFoot"), scale = root.Size[0] / 2, head = new T.Group(); head.position.y = 1.05 * scale; body.add(head); world.add(body); body.visible = false;
    for (const k of m.kids) { if (!k.CFrame || k.Transparency >= 1) continue; const [g, s] = shape(k), neon = k.Material === "Neon", o = new T.Mesh(G[g], neon ? new T.MeshBasicMaterial({ color: col(k.Color) }) : new T.MeshLambertMaterial({ color: col(k.Color) })); o.castShadow = !neon; o.receiveShadow = !neon; o.name = k.n;
      o.matrix = inv.clone().multiply(mat4(k.CFrame)).multiply(new T.Matrix4().makeScale(...s)); o.matrixAutoUpdate = false; const limb = /^(Left|Right).*(Arm|Hand|Leg|Foot)$/.exec(k.n);
      if (limb && !tall) { const leg = /Leg|Foot/.test(k.n), key = limb[1] + leg, y = (leg ? -.8 : .85) * scale; if (!joints[key]) { const j = joints[key] = new T.Group(); j.position.y = y; body.add(j); } o.matrix.premultiply(new T.Matrix4().makeTranslation(0, -y, 0)); joints[key].add(o); } else if (!tall && inv.clone().multiply(mat4(k.CFrame)).elements[13] > 1.05 * scale) { o.matrix.premultiply(new T.Matrix4().makeTranslation(0, -1.05 * scale, 0)); head.add(o); } else body.add(o); }
    people[name] = { body, joints, tall, scale, head };
  }
  const ambient = new T.HemisphereLight(0xffffff, 0xffffff, 1), sun = new T.DirectionalLight(0xffffff, 1); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -60, right: 60, top: 60, bottom: -60, far: 300 }); sun.shadow.normalBias = .08; world.add(ambient, sun, sun.target);
  const glow = [...Array(5)].map(() => { const l = new T.PointLight(0xffc67a, 0, 40, 1.2); world.add(l); return l; }), spot = new T.SpotLight(0xffd08a, 0, 60, .95, .35, .9); spot.castShadow = true; spot.shadow.mapSize.set(1024, 1024); spot.shadow.normalBias = .05; world.add(spot, spot.target);
  const page = document.createElement("canvas"); page.width = W; page.height = H; const x = page.getContext("2d"); document.body.append(page);
  const MOOD = { day: ["#8d5a6c", "#c98f96", 0xffd9c8, 0x6b4a66, 2.0, 0xffb27a, 2.6, [-70, 38, 40], 90, 330], dusk: ["#241c3c", "#7c4a66", 0xb99ac8, 0x3a2c4c, 1.5, 0xff8a6a, 1.1, [-70, 24, 30], 60, 260], night: ["#070814", "#1a1e3e", 0x6f80c8, 0x20223c, 1.15, 0x8fa4ff, .7, [40, 80, 50], 40, 190] };
  const skies = Object.fromEntries(Object.entries(MOOD).map(([k, m]) => { const c = document.createElement("canvas"); c.width = 8; c.height = 256; const g = c.getContext("2d"), f = g.createLinearGradient(0, 0, 0, 256); f.addColorStop(0, m[0]); f.addColorStop(.62, m[1]); g.fillStyle = f; g.fillRect(0, 0, 8, 256); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; return [k, t]; }));
  const text = (s, y, size, color) => { x.font = `700 ${size}px Fredoka`; x.textAlign = "center"; x.textBaseline = "middle"; const rows = [""]; for (const q of s.split(" ")) { const n = (rows.at(-1) + " " + q).trim(); if (x.measureText(n).width > W * .84) rows.push(q); else rows[rows.length - 1] = n; } x.lineJoin = "round"; x.lineWidth = size * .26; x.strokeStyle = "#120c1a"; rows.forEach((r, n) => { const v = y + (n - (rows.length - 1) / 2) * size * 1.14; x.strokeText(r, W / 2, v); x.fillStyle = color; x.fillText(r, W / 2, v); }); };
  window.frame = (shot, t, total, look) => {
    const m = MOOD[look.mood]; world.background = skies[look.mood]; world.fog = new T.Fog(m[1], m[8], m[9]); ambient.color.set(m[2]); ambient.groundColor.set(m[3]); ambient.intensity = m[4]; sun.color.set(m[5]); sun.intensity = m[6];
    const [p, q, fov] = look.cam; cam.position.set(...p); cam.up.set(look.roll ?? 0, look.flip ? -1 : 1, 0); cam.lookAt(...q); cam.fov = (fov ?? 60) * 1.18; cam.updateProjectionMatrix(); sun.target.position.set(q[0], 0, q[2]); sun.position.set(q[0] + m[7][0], m[7][1], q[2] + m[7][2]);
    for (const a of Object.values(people)) a.body.visible = false;
    for (const [name, a, b, deg, o = {}] of look.put) { const k = people[name], s = o.size ?? 1; k.body.visible = true; const bob = o.walk ? Math.abs(Math.sin(o.walk)) * .12 : 0; k.body.position.set(a, ((k.tall ? 4 : 3 * k.scale) + bob) * s + (o.y ?? 0), b); k.body.rotation.order = "YXZ"; k.body.rotation.set(o.lean ?? 0, deg * Math.PI / 180, o.flip ? Math.PI : 0); k.head.rotation.x = o.nod ?? 0; k.body.scale.setScalar(s); const w = o.walk ? Math.sin(o.walk) * .7 : 0; for (const q of [...k.body.children, ...k.head.children]) if (/^(Eye|Mouth|Cheek)$/.test(q.name) && !k.tall) { q.visible = o.face !== "none"; if (q.name === "Eye") q.material.color.set(o.face === "red" ? 0xff2030 : 0x18141f); }
      for (const [n, j] of Object.entries(k.joints)) { const side = n.startsWith("Left") ? 1 : -1, leg = n.endsWith("true"); j.rotation.x = leg ? w * side : -w * side * .8; if (!leg && o.point && side < 0) j.rotation.x = 1.5; const up = !leg && side < 0 && o.wave !== undefined, a = up ? -.25 + Math.sin(o.wave * 9) * .3 : 0, sx = 1.5 * k.scale; if (!leg) { j.userData.y ??= j.position.y; j.rotation.order = "ZYX"; if (up) j.rotation.x = Math.PI; j.rotation.z = a; j.position.set(sx * (1 - Math.cos(a)), j.userData.y - sx * Math.sin(a), 0); } } if (k.tall && o.walk) k.body.rotation.z = Math.sin(o.walk * .5) * .03; }
    const lit = Object.entries(lamps).filter(([n]) => look.lamps === "all" || look.lamps?.includes(n)); for (const [n, l] of Object.entries(lamps)) l.bulb.material.color.set(lit.some(([k]) => k === n) ? 0xffd890 : 0x3a3644);
    const near = lit.map(([, l]) => l.at).concat((look.lights ?? [])).sort((a, b) => Math.hypot(a[0] - q[0], a[2] - q[2]) - Math.hypot(b[0] - q[0], b[2] - q[2])); glow.forEach((l, i) => { l.intensity = near[i] ? (look.mood === "day" ? 18 : 55) : 0; if (near[i]) l.position.set(near[i][0], near[i][1] - 1.6, near[i][2]); });
    if (look.spot) { spot.intensity = 480; spot.position.set(...look.spot); spot.target.position.set(look.spot[0], 0, look.spot[2] + .01); } else spot.intensity = 0;
    for (const [h, l] of Object.entries(doors)) for (const o of l) { o.userData.c ??= o.material.color.clone(); o.material.color.copy(o.userData.c); if (look.doors?.[h]) o.material.color.set(look.doors[h]).multiplyScalar(o === l[0] ? 1 : .75); }
    gl.render(world, cam); x.drawImage(gl.domElement, 0, 0);
    const v = x.createRadialGradient(W / 2, H / 2, H * .3, W / 2, H / 2, H * .68); v.addColorStop(0, "rgba(10,4,16,0)"); v.addColorStop(1, `rgba(${look.red ? "120,0,14" : "10,4,16"},.62)`); x.fillStyle = v; x.fillRect(0, 0, W, H);
    if (look.fade) { x.fillStyle = `rgba(6,3,10,${look.fade})`; x.fillRect(0, 0, W, H); }
    if (look.title) { text("WRONGWICK", H * .12, 112, "#ffce6e"); text("play it on Roblox", H * .222, 50, "#ffffff"); }
    for (const [s, y, size, color] of look.words ?? []) text(s, H * y, size, color);
    if (look.cap) text(look.cap, H * (look.title ? .955 : .77), 54 * (1 + .12 * Math.max(0, 1 - look.capAge / .12)), look.hot ? "#ff6468" : "#ffffff");
    return page.toDataURL("image/jpeg", .93);
  };
}
const shots = SHOTS[number]; let start = 0; const timeline = shots.map((s) => { const r = { s, from: start }; start += s.d; return r; }); const total = start;
// A felirat szakaszokra bontva jelenik meg, a hosszukkal arányos ideig.
function look(time) {
  const { s, from } = timeline.findLast((e) => time >= e.from - 1e-6), t = time - from, k = t / s.d; const l = { mood: "day", lamps: "all", put: [], ...s, ...(s.at?.(t, k) ?? {}) }; delete l.at;
  if (typeof s.cam === "function") l.cam = s.cam(t, k); if (typeof s.put === "function") l.put = s.put(t, k);
  const caps = [s.say ?? []].flat(), len = caps.reduce((a, c) => a + c.length + 8, 0); let u = 0; for (const c of caps) { const part = (c.length + 8) / len * s.d; if (t < u + part + 1e-6) { l.cap = c; l.capAge = t - u; break; } u += part; } return l;
}
const three = process.env.THREE, font = readFileSync(process.env.FONT).toString("base64");
const server = createServer((q, r) => { if (q.url === "/") { r.setHeader("content-type", "text/html"); r.end(`<style>@font-face{font-family:Fredoka;font-weight:700;src:url(data:font/woff2;base64,${font})}body{margin:0;font-family:Fredoka;font-weight:700}</style>x<script type="module">import * as T from "/build/three.module.js"; await document.fonts.load("700 40px Fredoka"); window.T = T;</script>`); } else { r.setHeader("content-type", "text/javascript"); r.end(readFileSync(three + q.url)); } }).listen(0);
const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] }), page = await browser.newPage({ viewport: { width: W, height: H } }); page.on("pageerror", (e) => { console.log("HIBA: " + e.message); process.exit(1); });
await page.goto(`http://localhost:${server.address().port}/`); await page.waitForFunction(() => window.T); await page.evaluate(`(${setup})(${JSON.stringify({ map: day.map, cast, W, H })})`);
const shoot = async (t) => Buffer.from((await page.evaluate(([l, t]) => window.frame(null, t, 0, l), [look(t), t])).split(",")[1], "base64");
if (stills) for (const t of stills) writeFileSync(`${out}/${number}-${String(t).padStart(4, "0")}.jpg`, await shoot(t));
else {
  writeFileSync(`${out}/${number}.json`, JSON.stringify({ total, cuts: timeline.map((e) => e.from), sfx: timeline.flatMap(({ s, from }) => (s.sfx ?? []).map(([t, n]) => [from + t, n])) }));
  execFileSync("python3", [new URL("sound.py", import.meta.url).pathname, `${out}/${number}.json`, `${out}/${number}.wav`]);
  const ff = spawn("ffmpeg", ["-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", FPS, "-c:v", "mjpeg", "-i", "-", "-i", `${out}/${number}.wav`, "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", "-preset", "fast", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", `${out}/${number > 5 ? "town" : "wrongwick"}-${number}.mp4`], { stdio: ["pipe", "inherit", "inherit"] });
  const t0 = Date.now(); for (let f = 0; f < total * FPS; f++) { const b = await shoot(f / FPS); if (!ff.stdin.write(b)) await new Promise((r) => ff.stdin.once("drain", r)); } ff.stdin.end(); await new Promise((r) => ff.on("close", r)); console.log(`${number}. videó: ${total} mp, ${((Date.now() - t0) / 1000).toFixed(0)} mp alatt`);
}
await browser.close(); server.close();
