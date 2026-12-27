// A Feed the Giant Hamster! videóinak színpada: a stage.js fényeit, embereit és utómunkáját használja,
// a várost, a hörcsögöt és az ételeket pedig a játék saját adataiból építi (hamster-shots.mjs, props).
import { T, G, MOOD, extra, people, rgb, world } from "./stage.js";
import { ballG, buildMap, effects, r, soft } from "./toys.js";

MOOD.gold = { ...MOOD.bright, top: 0x4a78d8, low: 0xffd9a8, cloud: 0xfff0d8, sun: 0xffc98a, si: 3, dir: [-80, 58, 60], fog: 0xffdcb4, hi: [1.07, 1.0, .9] };
extra.title = ["FEED THE GIANT HAMSTER!", 67, .195];
let rigs, looks; const made = {}, pantry = {}, hidden = [];

extra.build = (map, props) => { ({ rigs, looks } = props); buildMap(map, () => { const a = r() * 6.283, d = 30.5 + r() * 17, x = Math.cos(a) * d, z = Math.sin(a) * d; return Math.min(Math.abs(x), Math.abs(z)) > 7 && [x, z]; }, 7000); };

// --- hörcsög: a darabok helye és a mozgásuk megegyezik a Rig.pose-éval
const rot = (r) => new T.Matrix4().set(r[0], r[1], r[2], 0, r[3], r[4], r[5], 0, r[6], r[7], r[8], 0, 0, 0, 0, 1);
function rig(kind, slot) {
  return made[kind + "/" + slot] ??= (() => { const g = new T.Group(); g.matrixAutoUpdate = false; world.add(g); hidden.push(g); const pieces = rigs[kind].map((p) => { const c = rgb(p.color), neon = p.material === "Neon"; const mat = neon ? new T.MeshBasicMaterial({ color: c.multiplyScalar(1.35) }) : /^(Eye|Nose)/.test(p.name) ? soft(c, false, 90) : p.material === "Metal" ? soft(c, false, 40) : soft(c, p.fur); const o = new T.Mesh(ballG, mat); o.matrixAutoUpdate = false; o.castShadow = !neon; o.receiveShadow = !neon && !/^(Eye|Glint|Spark)/.test(p.name); g.add(o); return { ...p, o, spin: rot(p.turn), c0: mat.color.clone() }; }); return { g, pieces }; })();
}
function pose(k, { h = 2.4, x = 0, y = 0, z = 0, deg = 180, spin = 0, lean = 0, tall = 1, mouth = 0, eyes = 1, cheeks = 0, wave = 0, brow = 0, rainbow }) {
  const wide = 1 - (tall - 1) * .6, m = new T.Matrix4(), t = new T.Matrix4(); k.g.visible = true;
  k.g.matrix.makeTranslation(x, y, z).multiply(t.makeRotationZ(lean)).multiply(t.makeRotationY(deg * Math.PI / 180)).multiply(t.makeTranslation(0, h * .43, 0)).multiply(t.makeRotationX(spin)).multiply(t.makeTranslation(0, -h * .43, 0));
  for (const p of k.pieces) { let [sx, sy, sz] = p.size, [ax, ay, az] = p.at; const side = ax < 0 ? -1 : 1;
    if (p.move === "mouth") { sx *= .7 + .7 * mouth; sy *= .25 + 1.2 * mouth; ay -= .05 * mouth; }
    else if (p.move === "eye") { sy = Math.max(.012, sy * eyes); ay = .77 + (ay - .77) * eyes; }
    else if (p.move === "brow") ay += brow * .03;
    else if (p.move === "cheek") { const f = 1 + .35 * cheeks; sx *= f; sy *= f; sz *= f; ax *= 1 + .15 * cheeks; }
    else if (p.move === "arm") ay += wave * -side * .05 + Math.abs(wave) * .03;
    p.o.matrix.makeTranslation(ax * wide * h, ay * tall * h, az * wide * h).multiply(p.spin).multiply(m.makeScale(sx * wide * h, sy * tall * h, sz * wide * h));
    if (p.fur && rainbow !== undefined) p.o.material.color.setHSL((((rainbow * .1 + p.at[1] * .45 + p.at[0] * .25) % 1) + 1) % 1, 1, .72, T.SRGBColorSpace);
  }
}

// --- ételek, pukkanások, hullámok
function food(kind) {
  const p = pantry[kind] ??= { used: 0, l: [] }; let g = p.l[p.used++]; if (g) { g.visible = true; return g; }
  g = new T.Group(); g.rotation.order = "YXZ"; for (const [shp, size, at, turn, color, mat] of looks[kind]) { const c = rgb(color), o = new T.Mesh(shp === "egg" ? ballG : shp === "rod" ? G.cyl : G[shp], mat ? new T.MeshBasicMaterial({ color: c.multiplyScalar(1.25) }) : soft(c)); o.matrix = new T.Matrix4().makeTranslation(...at).multiply(rot(turn)).multiply(new T.Matrix4().makeScale(...(shp === "rod" ? [size[0], Math.min(size[1], size[2]), Math.min(size[1], size[2])] : size))); o.matrixAutoUpdate = false; o.castShadow = o.receiveShadow = !mat; g.add(o); }
  world.add(g); p.l.push(g); return g;
}
extra.frame = (look, _, time) => {
  hidden.forEach((g) => (g.visible = false)); for (const p of Object.values(pantry)) { p.used = 0; p.l.forEach((g) => (g.visible = false)); }
  (look.pets ?? []).forEach((s, n) => { const blink = (time * .37 + n * .3) % 1 < .045 ? .08 : 1, breath = Math.sin(time * 2.2 + n) * .012; pose(rig(s.kind ?? 1, n), { ...s, eyes: Math.min(s.eyes ?? 1, blink), tall: (s.tall ?? 1) + breath, rainbow: s.kind === 4 ? time * 3 : undefined }); });
  for (const [kind, at, size, rx = 0, ry = 0] of look.foods ?? []) { const g = food(kind); g.position.set(...at); g.scale.setScalar(size); g.rotation.set(rx, ry, 0); }
  // Ételtorony a gyerekek hátán
  for (const [name, , , , o = {}] of look.put) if (o.bag) { const b = people[name].body, [kind, many] = o.bag; b.updateMatrixWorld(); for (let k = 0; k < many; k++) { const g = food(kind), sway = Math.sin((o.walk ?? time) * 1 - k * .35) * .035 * k; g.position.set(sway, .5 + k * .98, 1.15).applyMatrix4(b.matrixWorld); g.scale.setScalar(.62 * (o.size ?? 1)); g.quaternion.setFromRotationMatrix(b.matrixWorld); g.rotateY(k * .5); } }
  effects(look);
};
