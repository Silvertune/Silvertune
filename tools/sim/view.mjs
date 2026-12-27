// Képet készít a játék egy jelenetéről Studio nélkül (three.js + Chromium).
//   node tools/sim/run.mjs --dump MAPPA --start 1 --chapters 1
//   THREE=.../node_modules/three node tools/sim/view.mjs MAPPA/01.json KIMENET név=x,y,z>x,y,z ...
//   vagy név=@Lumi,távolság,magasság,szög
// A "gui" név a képernyő feliratait rajzolja ki; W és H legyen ugyanaz, mint a run.mjs --screen WxH.
// TOUCH=1: bejelöli, hol vannak telefonon a Roblox saját gombjai. A fények csak KÖZELÍTIK a Robloxét:
// formák és színek ellenőrzésére jó, a pontos világosság megítélésére nem.
import { readFileSync, mkdirSync } from "node:fs";
import { createServer } from "node:http";
import { createRequire } from "node:module";
const { chromium } = createRequire(process.env.PLAYWRIGHT ?? "/opt/node22/lib/node_modules/")("playwright");
const [, , file, out, ...shots] = process.argv; mkdirSync(out, { recursive: true });
const scene = readFileSync(file, "utf8"), W = Number(process.env.W ?? 1000), H = Number(process.env.H ?? 600);

function draw(S, W, H) {
  const T = window.T, V = (a) => new T.Vector3(a[0], a[1], a[2]), L = S.lighting, C = (a) => new T.Color().setRGB(a[0] / 255, a[1] / 255, a[2] / 255, T.SRGBColorSpace);
  const world = new T.Scene(); const renderer = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); renderer.setSize(W, H); document.body.append(renderer.domElement);
  renderer.toneMapping = T.NoToneMapping; const gain = 2 ** L.ExposureCompensation;
  const sky = L.ClockTime > 5 ? [235, 170, 165] : [10, 12, 30]; world.background = C(sky);
  if (L.FogEnd < 1000) { world.fog = new T.Fog(C(L.FogColor), L.FogStart, L.FogEnd); world.background = C(L.FogColor); }
  world.add(new T.AmbientLight(C(L.Ambient), 9 * gain));
  // Nappali pálya (van Atmosphere): égbolt színátmenettel, erős nap, világos árnyék.
  const day = L.kids.find((k) => k.c === "Atmosphere");
  if (day) { world.children.forEach((x) => x.isAmbientLight && (x.intensity = .35)); const c = document.createElement("canvas"); c.width = 4; c.height = 256; const x = c.getContext("2d"), g = x.createLinearGradient(0, 0, 0, 256); g.addColorStop(0, "#4aa3f0"); g.addColorStop(.55, "#a9dcff"); g.addColorStop(1, "#eaf7ff"); x.fillStyle = g; x.fillRect(0, 0, 4, 256); world.background = new T.CanvasTexture(c); world.background.colorSpace = T.SRGBColorSpace; world.fog = new T.Fog(0xcfeaff, 150, 700);
    world.add(new T.HemisphereLight(0xdcebff, 0xb7c79a, 1.75)); const sun = new T.DirectionalLight(0xfff0d2, 2.5); sun.position.set(-80, 130, 90); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); Object.assign(sun.shadow.camera, { left: -150, right: 150, top: 150, bottom: -150, far: 420 }); sun.shadow.normalBias = .15; sun.shadow.radius = 3; world.add(sun); }
  else if (S.people) { world.add(new T.HemisphereLight(C(L.OutdoorAmbient), C(L.Ambient), 3.2 * gain)); const sun = new T.DirectionalLight(L.ClockTime > 19 ? 0x8fa4ff : L.ClockTime > 10 && L.ClockTime < 16 ? 0xfff4e0 : 0xffb27a, L.Brightness * 1.1 * gain); sun.position.set(-90, L.ClockTime > 19 ? 90 : 42, 50); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); Object.assign(sun.shadow.camera, { left: -110, right: 110, top: 110, bottom: -110, far: 320 }); sun.shadow.normalBias = .12; world.add(sun); }
  const lights = [], textures = {};
  const grain = (m) => textures[m] ??= (() => { const c = document.createElement("canvas"); c.width = c.height = 128; const x = c.getContext("2d"); x.fillStyle = "#fff"; x.fillRect(0, 0, 128, 128); let r = 7; const rnd = () => (r = r * 16807 % 2147483647) / 2147483647;
    for (let i = 0; i < 500; i++) { x.fillStyle = `rgba(0,0,0,${rnd() * 0.09})`; if (/Wood/.test(m)) x.fillRect(rnd() * 128, rnd() * 128, 30 + rnd() * 60, 1); else x.fillRect(rnd() * 128, rnd() * 128, 2, 2); }
    if (m === "WoodPlanks") { x.fillStyle = "rgba(0,0,0,.3)"; for (let i = 0; i < 4; i++) x.fillRect(0, i * 32, 128, 1.5); } const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.colorSpace = T.SRGBColorSpace; return t; })();
  const wedge = () => { const s = new T.Shape([[-.5, -.5], [.5, -.5], [.5, .5]].map((p) => new T.Vector2(...p))); const g = new T.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false }); g.translate(0, 0, -.5); g.rotateY(-Math.PI / 2); return g; };
  const G = { box: new T.BoxGeometry(), ball: new T.SphereGeometry(.5, day ? 32 : 24, day ? 22 : 16), cyl: new T.CylinderGeometry(.5, .5, 1, 28).rotateZ(Math.PI / 2), wedge: wedge(), headcyl: new T.CylinderGeometry(.5, .5, 1, 28) };
  let parts = 0;
  const add = (function add(i, up) {
    if (i.c === "BillboardGui") { const t = i.kids.find((k) => k.Text); if (!t) return; const c = document.createElement("canvas"); c.width = 560; c.height = 280; const x = c.getContext("2d"); x.font = `800 ${Math.min(220, 860 / t.Text.length)}px Arial`; x.textAlign = "center"; x.textBaseline = "middle"; x.lineWidth = 16; x.strokeText(t.Text, 280, 140); x.fillStyle = "#fff"; x.fillText(t.Text, 280, 140);
      const o = new T.Sprite(new T.SpriteMaterial({ map: new T.CanvasTexture(c), depthTest: false, fog: false })); o.scale.set(14, 7, 1); o.position.set(up.CFrame[0], up.CFrame[1] + 8, up.CFrame[2]); world.add(o); return; }
    if (i.c === "SurfaceGui") { if (i.Enabled === false) return; const t = i.kids.find((k) => k.Text); if (!t) return; const [w, h] = up.Size, c = document.createElement("canvas"); c.width = w * 40; c.height = h * 40; const x = c.getContext("2d"); x.font = `800 ${t.TextSize}px Arial`; x.fillStyle = "#f0eae2"; x.textAlign = "center"; x.textBaseline = "middle";
      const rows = [""]; for (const word of t.Text.split(" ")) { const n = (rows.at(-1) + " " + word).trim(); if (x.measureText(n).width > c.width * .94) rows.push(word); else rows[rows.length - 1] = n; } rows.forEach((r, n) => x.fillText(r, c.width / 2, c.height / 2 + (n - (rows.length - 1) / 2) * t.TextSize));
      const o = new T.Mesh(new T.PlaneGeometry(w, h).rotateY(Math.PI), new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), transparent: true })), [a, b, d, ...r] = up.CFrame; o.matrix = new T.Matrix4().set(r[0], r[1], r[2], a, r[3], r[4], r[5], b, r[6], r[7], r[8], d, 0, 0, 0, 1).multiply(new T.Matrix4().makeTranslation(0, 0, -up.Size[2] / 2 - .03)); o.matrixAutoUpdate = false; world.add(o); return; }
    if (i.CFrame && Array.isArray(i.Size)) {
      up = i; const mesh = i.kids.find((k) => k.c === "SpecialMesh"); let s = i.Size, g = i.c === "WedgePart" ? "wedge" : i.Shape === "Ball" ? "ball" : i.Shape === "Cylinder" ? "cyl" : "box";
      if (g === "ball") s = Array(3).fill(Math.min(...s)); if (g === "cyl") { const d = Math.min(s[1], s[2]); s = [s[0], d, d]; } if (mesh) g = { Sphere: "ball", Cylinder: "cyl" }[mesh.MeshType] ?? g;
      if (i.n === "Head" && !mesh && !i.Shape && s[0] === s[2]) g = "headcyl"; // a Roblox alapfeje kerek
      parts++;
      if (i.Transparency < 1) {
        const c = i.Color ? C(i.Color) : new T.Color(.6, .6, .6), m = i.Material, neon = m === "Neon";
        const mat = neon ? new T.MeshBasicMaterial({ color: c }) : new T.MeshStandardMaterial({ color: c, roughness: m === "Metal" || m === "Glass" ? .35 : .85, metalness: m === "Metal" ? .4 : 0 });
        if (/Wood|Fabric|Concrete|Grass|Carpet|Ground|Shingles/.test(m ?? "")) { const t = grain(m).clone(); const k = [...s].sort((a, b) => b - a); t.repeat.set(k[0] / 8, k[1] / 8); mat.map = t; }
        if (i.Transparency > 0) { mat.transparent = true; mat.opacity = 1 - i.Transparency; }
        const o = new T.Mesh(G[g], mat); const [x, y, z, ...r] = i.CFrame; const b = new T.Matrix4().set(r[0], r[1], r[2], x, r[3], r[4], r[5], y, r[6], r[7], r[8], z, 0, 0, 0, 1);
        o.matrix = b.multiply(new T.Matrix4().makeScale(...s)); o.matrixAutoUpdate = false; o.castShadow = !neon && i.CastShadow && !i.Transparency; o.receiveShadow = true; world.add(o);
      }
    }
    if (/Light$/.test(i.c) && i.Enabled && i.Brightness > 0) lights.push({ i, p: V(up.CFrame).add(i.c === "SurfaceLight" ? new T.Vector3() : new T.Vector3()) });
    i.kids.forEach((k) => add(k, up));
  }); add(S.map); (S.people ?? []).forEach((p) => add(p));
  document.title = parts + " elem, " + lights.length + " fény";
  const live = lights.map(({ i, p }) => { const l = new T.PointLight(C(i.Color), i.Brightness * 26 * gain, i.Range, 1.1); l.position.copy(p); if (i.c === "SurfaceLight") l.position.y -= .5; if (i.Shadows) l.shadow.mapSize.set(512, 512), l.shadow.bias = -.004, l.shadow.normalBias = .04; world.add(l); return { l, s: i.Shadows }; });
  const cam = new T.PerspectiveCamera(70, W / H, .1, 600); renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFSoftShadowMap;
  const k = L.kids.find((x) => x.c === "ColorCorrectionEffect");
  if (k) renderer.domElement.style.filter = `saturate(${1 + k.Saturation}) contrast(${1 + k.Contrast})`;
  window.shoot = (a, b) => { cam.position.set(...a); cam.lookAt(...b); const near = [...live].sort((x, y) => x.l.position.distanceTo(cam.position) - y.l.position.distanceTo(cam.position)); near.forEach((x, n) => { x.l.visible = n < 12; x.l.castShadow = x.s && n < 4; }); renderer.render(world, cam); };
}
function gui(S, W, H, touch) {
  const rgb = (c, t = 0) => `rgba(${c.map(Math.round)},${1 - t})`, FONTS = { GothamMedium: "500 1em Montserrat,Arial", GothamBold: "700 1em Montserrat,Arial", IndieFlower: "1em cursive", FredokaOne: "800 1em 'Arial Rounded MT Bold',Nunito,Arial" };
  document.body.style.cssText = `margin:0;width:${W}px;height:${H}px;position:relative;overflow:hidden;background:#5b4a50`;
  if (touch) { const small = Math.min(W, H) <= 500, j = small ? 70 : 120; for (const [x, y, w, h, t] of [[12, 7, 44, 44, "≡"], [64, 7, 44, 44, "chat"], [W - (j * 1.5 - 10), H - (small ? j + 20 : j * 1.75), j, j, "ugrás"], [0, H * 0.55, W * 0.4, H * 0.45, "mozgás"]]) { const o = document.createElement("div"); o.style.cssText = `position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;box-sizing:border-box;border:2px dashed #0ff8;color:#0ffb;font:11px Arial;display:flex;align-items:center;justify-content:center;z-index:99`; o.textContent = t; document.body.append(o); } }
  (function add(i, parent) {
    let el = parent; if (/Frame|Text/.test(i.c)) {
      if (i.Visible === false) return; el = document.createElement("div"); const u = (v, n) => `calc(${v[n * 2] * 100}% + ${v[n * 2 + 1]}px)`; const P = i.Position?.a ?? [0, 0, 0, 0], Z = i.Size?.a ?? [0, 0, 0, 0], A = i.AnchorPoint ?? { x: 0, y: 0 };
      el.style.cssText = `position:absolute;box-sizing:border-box;left:${u(P, 0)};top:${u(P, 1)};width:${i.AutomaticSize ? "max-content" : u(Z, 0)};height:${u(Z, 1)};transform:translate(${-A.x * 100}%,${-A.y * 100}%);z-index:${i.ZIndex ?? 1};${i.Rotation ? `rotate:${i.Rotation}deg;` : ""}`;
      const scale = i.kids.find((k) => k.c === "UIScale")?.Scale; if (scale) { el.style.transformOrigin = `${A.x * 100}% ${A.y * 100}%`; el.style.transform = `translate(${-A.x * 100}%,${-A.y * 100}%) scale(${scale})`; }
      const g = i.kids.find((k) => k.c === "UIGradient"), bg = i.BackgroundColor3 ?? [163, 162, 165], t = i.BackgroundTransparency ?? 0;
      if (g) { const a = (g.Transparency?.k ?? [[0, 0], [1, 0]]); const f = (n) => { const c = g.Color ? [g.Color.a, g.Color.b] : [[255, 255, 255], [255, 255, 255]]; return bg.map((v, j) => v * (c[0][j] + (c[1][j] - c[0][j]) * n) / 255); }; el.style.background = `linear-gradient(${(g.Rotation ?? 0) + 90}deg,${a.map(([n, v]) => rgb(f(n), 1 - (1 - t) * (1 - v)) + ` ${n * 100}%`)})`; } else el.style.background = rgb(bg, t);
      for (const k of i.kids) { if (k.c === "UICorner") el.style.borderRadius = `${k.CornerRadius.a[0] * 100 || k.CornerRadius.a[1]}${k.CornerRadius.a[0] ? "%" : "px"}`; if (k.c === "UIStroke" && k.ApplyStrokeMode === "Contextual" && i.Text) { const w = k.Thickness, c = rgb(k.Color, k.Transparency ?? 0); el.style.textShadow = Array.from({ length: 12 }, (_, n) => `${Math.cos(n / 1.9) * w}px ${Math.sin(n / 1.9) * w}px 0 ${c}`).join(); } else if (k.c === "UIStroke") el.style.boxShadow = `0 0 0 ${k.Thickness}px ${rgb(k.Color, k.Transparency ?? 0)}`; if (k.c === "UIPadding") el.style.padding = `0 ${k.PaddingRight?.a[1] ?? 0}px 0 ${k.PaddingLeft?.a[1] ?? 0}px`; }
      if (i.Text) { const d = document.createElement("div"); d.textContent = i.Text; const x = { Left: "left", Right: "right" }[i.TextXAlignment] ?? "center"; el.style.display = "flex"; el.style.alignItems = i.TextYAlignment === "Top" ? "flex-start" : "center"; d.style.cssText = `width:100%;text-align:${x};white-space:${i.TextWrapped ? "pre-wrap" : "pre"};`; el.style.font = FONTS[i.Font] ?? "1em Arial"; el.style.fontSize = i.TextSize + "px"; el.style.color = rgb(i.TextColor3 ?? [0, 0, 0], i.TextTransparency ?? 0); el.append(d); }
      if (i.c === "ScrollingFrame") el.style.overflow = "hidden"; parent.append(el);
    } i.kids.forEach((k) => add(k, el));
  })(S.gui, document.body);
}
// név=@Lumi,távolság,magasság,szög: egy szereplő elölről (szög 0), oldalról (90) vagy hátulról (180)
function portrait([who, d, h, deg = 0]) { const deep = (i) => i.n === who && i.c === "Model" ? i : i.kids.map(deep).find(Boolean), m = deep(JSON.parse(scene).map), r = m.kids.find((k) => k.n === "HumanoidRootPart").CFrame, t = Math.atan2(-r[5], -r[11]) + deg * Math.PI / 180;
  return [[r[0] + Math.sin(t) * d, r[1] + Number(h), r[2] + Math.cos(t) * d], [r[0], r[1] + Number(h) * 0.9, r[2]]]; }
const three = process.env.THREE;
const server = createServer((q, r) => { if (q.url === "/") { r.setHeader("content-type", "text/html"); r.end(`<body style="margin:0"><script type="module">import * as T from "/build/three.module.js"; window.T = T;</script>`); } else { r.setHeader("content-type", "text/javascript"); r.end(readFileSync(three + q.url)); } }).listen(0);
const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] }); const page = await browser.newPage({ viewport: { width: W, height: H } }); page.on("pageerror", (e) => console.log("HIBA: " + e.message));
if (shots.some((s) => s !== "gui")) {
  await page.goto(`http://localhost:${server.address().port}/`); await page.waitForFunction(() => window.T); await page.evaluate(`(${draw})(${scene},${W},${H})`); console.log(await page.title());
  for (const s of shots) { const [n, v] = s.split("="); if (!v) continue; const [a, b] = v[0] === "@" ? portrait(v.slice(1).split(",")) : v.split(">").map((x) => x.split(",").map(Number)); await page.evaluate(([a, b]) => window.shoot(a, b), [a, b]); await page.screenshot({ path: `${out}/${n}.png` }); }
}
if (shots.includes("gui")) { await page.goto("about:blank"); await page.evaluate(`(${gui})(${scene},${W},${H},${process.env.TOUCH ? 1 : 0})`); await page.screenshot({ path: `${out}/gui.png` }); }
await browser.close(); server.close();
