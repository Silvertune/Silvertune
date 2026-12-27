// A Ground Your Parents! videóinak színpada: a ház és a család a játék dumpjából épül, a mozdulatok az Actors.client.luau-t követik.
import { T, G, H, MOOD, W, cam, extra, hex, mat4, rgb, shape, world } from "./stage.js";
import { ballG, buildMap, effects, r, soft } from "./toys.js";

MOOD.bright = { ...MOOD.bright, top: 0x4fb4f4, low: 0xd8f0ff, cloud: 0xffeef6, b: 0xc8a890, sun: 0xffe0bc, dir: [-52, 84, 70] };
MOOD.moon = { top: 0x0c1440, low: 0x3a4a9c, cloud: 0x2c3a7c, a: 0x7f90e0, b: 0x3a3060, ai: .95, sun: 0x9fb4ff, si: .9, dir: [44, 70, 60], fog: 0x2a3676, fd: .002, gf: 0, star: 1, rim: 0x8fa8ff, sh: [.9, .96, 1.14], hi: [1.08, 1.0, .92], lamp: 1.15 };
extra.title = ["GROUND YOUR PARENTS!", 74, .205];
const people = {}, HEAD = /^(Head|Face|Hair|Bun|Cap|CapBrim|CapButton|Eye|EyeWhite|Cheek|Brow|Tear|Moustache|Glass|Glasses|Nose|Tongue|Smile|Frown|Earring|Beard)$/, ARM = /^(Sleeve|Forearm|Palm)$/, LEG = /^(Thigh|Shin|Shoe)$/;
const place = (up, o, m) => { o.matrix.copy(m); o.matrixAutoUpdate = false; o.castShadow = o.receiveShadow = !o.material.isMeshBasicMaterial; up.add(o); return o; }, solidOf = (i, color) => i.Material === "Neon" ? new T.MeshBasicMaterial({ color: color.clone().multiplyScalar(1.2) }) : soft(color, false, /^(Eye|Glasses|Nose)$/.test(i.n) ? 80 : 0);

function person(model) {
  const root = model.kids.find((k) => k.n === "HumanoidRootPart"), inv = mat4(root.CFrame).invert(), k = root.Size[1] / 2, one = new T.Matrix4().makeScale(1 / k, 1 / k, 1 / k), find = (n) => model.kids.find((p) => p.n === n), local = (p) => one.clone().multiply(inv).multiply(mat4(p.CFrame)), spot = (n) => new T.Vector3().setFromMatrixPosition(local(find(n))), tall = (n) => find(n).Size[1] / k;
  const yaw = new T.Group(), spin = new T.Group(), body = new T.Group(); yaw.add(spin); spin.add(body); world.add(yaw); const joint = (n, up) => { const g = new T.Group(), p = spot(n); g.position.set(p.x, p.y + tall(n) / 2 * up, p.z); body.add(g); return g; };
  const j = { head: joint("Head", -1), armL: joint("LeftUpperArm", .8), armR: joint("RightUpperArm", .8), legL: joint("LeftUpperLeg", .8), legR: joint("RightUpperLeg", .8), body }, happy = [], sad = [], eyes = []; let shirt;
  for (const p of model.kids) { if (!p.CFrame || p.n === "Held" || p.n === "Lampshade" || p.n === "HumanoidRootPart" || (p.Transparency >= 1 && !/^(Brow|Tear|Frown|Smile)$/.test(p.n))) continue;
    const m = local(p), x = m.elements[12], up = HEAD.test(p.n) ? j.head : ARM.test(p.n) ? (x < 0 ? j.armL : j.armR) : LEG.test(p.n) ? (x < 0 ? j.legL : j.legR) : body; if (up !== body) m.premultiply(new T.Matrix4().makeTranslation(-up.position.x, -up.position.y, -up.position.z));
    let [g, s] = shape(p); const o = place(up, new T.Mesh(g === "ball" ? ballG : G[g], solidOf(p, rgb(p.Color))), m.multiply(new T.Matrix4().makeScale(...s))); if (p.n === "Smile" || p.n === "Tongue") happy.push(o); if (/^(Brow|Tear|Frown)$/.test(p.n)) sad.push(o); if (p.n === "Eye" || p.n === "EyeWhite") eyes.push({ o, m: o.matrix.clone() }); if (p.n === "Body") shirt = o; }
  const size = find("Head").Size.map((v) => v / k), mid = size[1] / 2, open = new T.Group(); open.position.set(0, mid - .29 * size[1], -.475 * size[2]); j.head.add(open); const dark = new T.Mesh(ballG, soft(hex(0x6e2436))), tongue = new T.Mesh(ballG, soft(hex(0xff8a96))); dark.scale.set(.34, .36, .1); tongue.scale.set(.22, .14, .08); tongue.position.set(0, -.09, -.025); open.add(dark, tongue);
  const lids = [-1, 1].map((s) => { const o = new T.Mesh(ballG, soft(hex(0x2c2436))); o.scale.set(.26, .045, .08); o.position.set(s * .2 * size[0], mid + .04 * size[1], -.51 * size[2]); j.head.add(o); return o; });
  // Lámpaernyő: felül keskenyebb, belülről világít
  const shade = new T.Group(), on = new T.MeshBasicMaterial({ color: hex(0xffd98a).multiplyScalar(1.35), side: T.DoubleSide }), off = soft(hex(0xd8c08a)); off.side = T.DoubleSide; const cone = new T.Mesh(new T.CylinderGeometry(size[0] * .62, size[0] * 1.08, size[1] * 1.25, 36, 1, true), on); shade.add(cone); for (const [y, w] of [[.62, .62], [-.62, 1.08]]) { const o = new T.Mesh(new T.TorusGeometry(size[0] * w, .05, 8, 36).rotateX(Math.PI / 2), soft(hex(0xb88a4a))); o.position.y = y * size[1]; shade.add(o); } shade.position.y = mid + .62 * size[1]; j.head.add(shade);
  const wrap = new T.Group(); for (const [y, w, d, z] of [[.75, 1.3, 1.15, .12], [.2, 1.45, 1.4, -.1], [-.4, 1.4, 1.4, .14]]) { const o = new T.Mesh(new T.TorusGeometry(1, .12, 6, 40).rotateX(Math.PI / 2), soft(hex(0xffffff))); o.scale.set(w * .9, 2.2, d * .75); o.position.y = y; o.rotation.z = z; wrap.add(o); } body.add(wrap);
  const low = local(find("RightFoot")).elements[13] - tall("RightFoot") / 2; yaw.visible = false;
  return { yaw, spin, j, happy, sad, eyes, open, lids, shade, cone, on, off, wrap, k, base: -low, hand: local(find("RightHand")), top: j.head.position.y + size[1] * 1.15, tools: {} };
}
// Kellék a kézbe vagy a talp alá; más családtag kezébe is illik
function tool(p, deed) {
  return p.tools[deed] ??= (() => { const h = extra.held[deed], foot = ["scooter", "grill", "skate"].includes(deed), g = new T.Group(), k = h.root.Size[1] / 2, one = new T.Matrix4().makeScale(1 / k, 1 / k, 1 / k), up = foot ? p.spin : p.j.armR, from = mat4((foot ? h.root : h.hand).CFrame).invert(), base = foot ? new T.Matrix4() : p.hand.clone().premultiply(new T.Matrix4().makeTranslation(-up.position.x, -up.position.y, -up.position.z));
    for (const i of h.parts) { const [s, size] = shape(i); place(g, new T.Mesh(s === "ball" ? ballG : G[s], solidOf(i, rgb(i.Color))), base.clone().multiply(one).multiply(from).multiply(mat4(i.CFrame)).multiply(new T.Matrix4().makeScale(...size))); } up.add(g); return g; })();
}
const S = Math.sin, A = Math.abs, PI = Math.PI;
// [emelkedés, x, y, z forgás, oldalra x, z] - ugyanaz, mint a játékban
const MOVES = {
  jump: (t) => { const n = t * 4.2; return [A(S(n)) * 4, 0, Math.floor(n / PI) % 3 === 2 ? n % PI * 2 : 0, S(t * 8.4) * .12]; }, munch: (t) => [0, -A(S(t * 9)) * .14, 0, S(t * 4) * .05], draw: (t) => [A(S(t * 5)) * .4, 0, S(t * 6) * .35, S(t * 6) * .1], lie: (t) => [S(t * 2) * .08, 0, 0, 0],
  stomp: (t) => [A(S(t * 7)) * 1.1, 0, S(t * 1.6) * .8, S(t * 7) * .22], dance: (t) => [A(S(t * 6)) * .7, 0, S(t * 3) * .6, 0], nod: (t) => [0, -A(S(t * 5)) * .2, 0, 0], spin: (t) => { const n = Math.min(t / 1.4, 1); return [S(n * PI) * 6, 0, n * PI * 8, 0]; }, tantrum: (t, h) => [1 - h + A(S(t * 14)) * .5, 0, t * 7, 0],
  sing: (t) => [A(S(t * 3)) * .3, .12 + S(t * 3) * .16, S(t * 1.5) * .5, S(t * 3) * .12], skate: (t) => [Math.max(0, S(t * 4.4)) * .9, 0, PI / 2, -Math.cos(t * 2.2) * .2, S(t * 2.2) * 4], race: (t) => [0, 0, PI - t * 3, .22, Math.cos(t * 3) * 3.6, S(t * 3) * 3.6], hug: (t) => [A(S(t * 4)) * .35, -.12, S(t * 2) * .35, S(t * 4) * .12],
  sulk: (t) => [t % 1.6 < .25 ? S(t % 1.6 / .25 * PI) * .5 : 0, -.2, S(t * 1.3) * .25, 0], lamp: (t) => [0, 0, 0, S(t * 16) * .02],
};
let door;
extra.build = (map, props) => {
  extra.held = props.held; for (const [n, m] of Object.entries(props.folk)) people[n] = person(m);
  buildMap(map, () => { const x = r() * 150 - 25, z = 17.5 + r() * 12.5, h = ((x + 25) % 50 + 50) % 50 - 25; return A(h) > 4.6 && Math.hypot(h + 11.5, z - 23) > 6.6 && !(h > 9.5 && h < 20.5 && z > 18.5 && z < 28) && A(h) < 24 && [x, z]; }, 5200, true);
  door = new T.Group(); const gate = new T.Mesh(G.box, soft(hex(0xff786e))), plate = new T.Mesh(G.box, soft(hex(0xe22834))); gate.scale.set(5.2, 3, .4); gate.position.set(7.1, 1.7, -2); plate.scale.set(6.6, 1.9, .4); plate.position.set(7.1, 9, -2);
  const c = document.createElement("canvas"); c.width = 660; c.height = 190; const x = c.getContext("2d"); x.font = "700 112px Fredoka"; x.fillStyle = "#fff"; x.textAlign = "center"; x.textBaseline = "middle"; x.fillText("GROUNDED", 330, 100); const k = new T.CanvasTexture(c); k.colorSpace = T.SRGBColorSpace; const sign = new T.Mesh(new T.PlaneGeometry(6.6, 1.9), new T.MeshBasicMaterial({ map: k, transparent: true })); sign.position.set(7.1, 9, -1.78); door.add(gate, plate, sign); world.add(door);
};
const boxes = [];
extra.frame = (look, _, time) => {
  for (const p of Object.values(people)) p.yaw.visible = false; door.visible = !!look.door;
  (look.folk ?? []).forEach(([name, x, z, deg, o = {}], n) => { const p = people[name], k = p.k * (o.size ?? 1), t = o.t ?? time, h = p.base * p.k, [up, rx, ry, rz, dx = 0, dz = 0] = (o.walk !== undefined ? [A(S(o.walk)) * (o.sneak ? .35 : .15), o.sneak ? -.16 : 0, 0, S(o.walk) * (o.sneak ? .1 : .04)] : MOVES[o.act]?.(t, h)) ?? [0, 0, 0, 0], { j } = p;
    p.yaw.visible = true; const a = deg * PI / 180; p.yaw.position.set(x + (o.act === "race" ? dx : Math.cos(a) * dx), (o.lie ? 0 : h * (o.size ?? 1)) + up + (o.y ?? 0), z + dz); p.yaw.rotation.y = a; p.yaw.scale.setScalar(k);
    p.spin.rotation.set(rx, ry, rz); j.body.rotation.set(0, 0, 0); if (o.act === "tantrum") { p.spin.rotation.set(0, ry, 0); j.body.rotation.set(PI / 2, 0, S(t * 20) * .2); } if (o.lie) { p.yaw.rotation.y = 0; p.spin.rotation.set(-PI / 2, PI, 0); }
    const w = o.walk !== undefined ? S(o.walk) * .6 : o.act === "tantrum" ? S(t * 22) * .8 : 0, act = o.act; j.legL.rotation.x = act === "race" || act === "skate" ? 0 : w; j.legR.rotation.x = -j.legL.rotation.x; const hop = act === "jump" ? A(S(t * 4.2)) : 0, sway = S(t * 6) * .3;
    j.armL.rotation.set(-w, 0, 0); j.armR.rotation.set(w, 0, 0); const spread = (v) => { j.armL.rotation.z = -v; j.armR.rotation.z = v; };
    if (act === "jump" || act === "spin") spread(act === "spin" ? 2 : .5 + hop * 1.9); else if (act === "dance" || act === "stomp") { spread(1.3 + sway); j.armL.rotation.z -= sway * 2; } else if (act === "tantrum") spread(1.6 + S(t * 25) * .5); else if (act === "sulk" || act === "nod") { j.armL.rotation.x = j.armR.rotation.x = .5; } else if (act === "hug") j.armL.rotation.x = 1.1; else if (o.sneak) { j.armL.rotation.x = 1.2 + S(o.walk * 2) * .15; j.armR.rotation.x = 1.2 - S(o.walk * 2) * .15; }
    if (o.arms) { spread(o.arms * 1.4 + S(t * 5) * .15); if (act === "race") { spread(.1); j.armL.rotation.x = j.armR.rotation.x = 1.1; } } if (o.raise !== undefined) { j.armR.rotation.set(o.raise * 1.9 + (act === "munch" ? S(t * 9) * .18 : 0), 0, -o.raise * .3); }
    j.head.rotation.set(act === "sulk" ? -.12 : 0, o.look ?? 0, o.lamp || o.lie ? 0 : S(time * 1.7 + n * 2) * .05);
    const isSad = o.face === "sad", mouth = o.open ?? 0, blink = o.sleep || (time * .33 + n * .27) % 1 < .04; p.happy.forEach((m) => (m.visible = !isSad && mouth < .15)); p.sad.forEach((m) => (m.visible = isSad)); p.open.visible = mouth >= .15; p.open.scale.set(1, .35 + mouth * .8, 1); p.eyes.forEach((e) => (e.o.visible = !blink)); p.lids.forEach((l) => (l.visible = !!blink && p.eyes.length > 0));
    p.shade.visible = !!o.lamp; p.cone.material = o.lamp === "off" ? p.off : p.on; p.wrap.visible = !!o.wrap; for (const g of Object.values(p.tools)) g.visible = false; if (o.hold) tool(p, o.hold).visible = true; });
  (look.boxes ?? []).forEach(([at, size, color, turn], n) => { const o = boxes[n] ??= (() => { const b = new T.Mesh(G.box, soft(hex(0xffffff))); b.castShadow = b.receiveShadow = true; world.add(b); return b; })(); o.visible = true; o.position.set(...at); o.scale.set(...size); o.rotation.set(...turn); o.material.color.set(color); }); for (let n = look.boxes?.length ?? 0; n < boxes.length; n++) boxes[n].visible = false;
  effects(look);
};

// --- rajz a kép fölé: buborék, gomb, jegy
const box = (x, l, t, w, h, r, fill, line, wide) => { x.beginPath(); x.roundRect(l, t, w, h, r); x.fillStyle = fill; x.fill(); if (line) { x.lineWidth = wide; x.strokeStyle = line; x.stroke(); } }, label = (x, s, u, v, size, color) => { x.font = `700 ${size}px Fredoka`; x.textAlign = "center"; x.textBaseline = "middle"; x.fillStyle = color; x.fillText(s, u, v); };
const ages = {}; let last = 0;
extra.overlay = (x, look, time) => {
  x.save(); const seen = new Set();
  for (const [who, s] of look.talk ?? []) { const p = people[who], v = new T.Vector3(0, p.top + (p.shade.visible ? 1.5 : 0), 0); p.yaw.updateMatrixWorld(true); if (look.folk.find((f) => f[0] === who)[4]?.lie) v.set(0, p.top, -1); p.spin.localToWorld(v).project(cam);
    const key = who + s; seen.add(key); if (ages[key] === undefined || time < ages[key]) ages[key] = time; const pop = Math.min(1, .55 + (time - ages[key]) * 4.5), size = 58 * pop; x.font = `700 ${size}px Fredoka`; const w = x.measureText(s).width + 70 * pop, h = 116 * pop, u = Math.max(w / 2 + 34, Math.min(W - w / 2 - 34, (v.x + 1) / 2 * W)), b = Math.max(150, Math.min(H * .64, (1 - v.y) / 2 * H - 30)), tip = Math.max(u - w / 2 + 50, Math.min(u + w / 2 - 50, (v.x + 1) / 2 * W));
    x.shadowColor = "rgba(20,10,30,.35)"; x.shadowBlur = 24; x.shadowOffsetY = 8; box(x, u - w / 2, b - h, w, h, 44 * pop, "#fff", "#2c2436", 9); x.shadowColor = "transparent"; x.beginPath(); x.moveTo(tip - 20, b - 5); x.lineTo(tip, b + 30); x.lineTo(tip + 20, b - 5); x.fillStyle = "#fff"; x.fill(); x.lineJoin = "round"; x.stroke(); x.fillRect(tip - 21, b - 14, 42, 10); label(x, s, u, b - h / 2 + 3, size, "#2c2436"); }
  for (const k of Object.keys(ages)) if (!seen.has(k)) delete ages[k];
  if (look.button > 0) { const k = look.button, w = 760 * k, h = 210 * k, u = W / 2, v = H * .3; x.shadowColor = "rgba(20,10,30,.45)"; x.shadowBlur = 40; x.shadowOffsetY = 14; box(x, u - w / 2, v - h / 2 + 22 * k, w, h, 70 * k, "#8e1420"); x.shadowColor = "transparent"; box(x, u - w / 2, v - h / 2, w, h, 70 * k, "#f03a46", "#fff", 12 * k); label(x, "GROUNDED!", u, v + 6, 112 * k, "#fff"); }
  if (look.stamp) { const [who, grade, age] = look.stamp, k = 1 + 1.4 * Math.max(0, 1 - age / .14), u = W / 2, v = H * .235; x.translate(u, v); x.rotate(-.05); x.scale(k, k); x.globalAlpha = Math.min(1, age / .08); x.shadowColor = "rgba(20,10,30,.4)"; x.shadowBlur = 34; x.shadowOffsetY = 12; box(x, -300, -170, 600, 340, 40, "#fffaf0", "#2c2436", 10); x.shadowColor = "transparent"; for (let n = 0; n < 5; n++) { x.fillStyle = "#cfe2f6"; x.fillRect(-270, -78 + n * 48, 540, 4); } label(x, who, 0, -118, 62, "#2c2436"); label(x, grade, 0, 48, 210, { D: "#f07a1e", C: "#3a8ee8", F: "#e8283a" }[grade] ?? "#9a50d8"); x.beginPath(); x.ellipse(0, 40, 128, 108, .1, 0, 6.3); x.lineWidth = 9; x.strokeStyle = "#e8283a"; x.stroke(); }
  x.restore();
};
