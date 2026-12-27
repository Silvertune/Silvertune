// A Feed the Giant Hamster! videóinak színpada: a stage.js fényeit, embereit és utómunkáját használja,
// a várost, a hörcsögöt és az ételeket pedig a játék saját adataiból építi (hamster-shots.mjs, props).
import { T, G, MOOD, P, extra, hash, hex, mat4, people, rgb, shape, world } from "./stage.js";

MOOD.bright = { top: 0x1f86e8, low: 0xb4e0ff, cloud: 0xe8f6ff, a: 0xd4e6ff, b: 0xa8b483, ai: 1.5, sun: 0xffe6c4, si: 2.3, dir: [-58, 96, 66], fog: 0xb9e2ff, fd: .0006, gf: 0, star: 0, rim: 0xfff2d8, sh: [.97, .99, 1.05], hi: [1.04, .98, .95], lamp: 0 };
MOOD.gold = { ...MOOD.bright, top: 0x4a78d8, low: 0xffd9a8, cloud: 0xfff0d8, sun: 0xffc98a, si: 3, dir: [-80, 58, 60], fog: 0xffdcb4, hi: [1.07, 1.0, .9] };
extra.title = ["FEED THE GIANT HAMSTER!", 67, .195];
let rigs, looks; const made = {}, pantry = {}, hidden = [];

// Puha felület: a széleken világosabb, mint a rövid szőr; a fur finom szálmintát is kap.
function soft(color, fur, shine) {
  const m = shine ? new T.MeshPhongMaterial({ color, shininess: shine, specular: 0x8a8a94 }) : new T.MeshLambertMaterial({ color }); if (shine) return m;
  m.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace("#include <common>", "#include <common>\nvarying vec3 vO,vE,vR;").replace("#include <project_vertex>", "#include <project_vertex>\n vO=position; vE=-mvPosition.xyz; vR=normalMatrix*objectNormal;");
    s.fragmentShader = s.fragmentShader.replace("#include <common>", `#include <common>
      varying vec3 vO,vE,vR; float hh(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
      float hn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(hh(i),hh(i+vec2(1,0)),f.x),mix(hh(i+vec2(0,1)),hh(i+vec2(1,1)),f.x),f.y); }`)
      .replace("#include <color_fragment>", `#include <color_fragment>\n${fur ? "{ vec3 o=normalize(vO); float a=atan(o.x,o.z); float n=hn(vec2(a*26.+hn(o.xy*9.)*2.,o.y*9.)); diffuseColor.rgb*=.93+.13*n; }" : ""}`)
      .replace("#include <opaque_fragment>", "outgoingLight+=diffuseColor.rgb*pow(1.-abs(dot(normalize(vE),normalize(vR))),2.6)*.55;\n#include <opaque_fragment>");
  }; m.customProgramCacheKey = () => fur ? "fur" : "soft"; return m;
}

extra.build = (map, props) => {
  ({ rigs, looks } = props); const heaps = {}, signs = [], put = (key, m, c, g, mat, shadow) => (heaps[key] ??= { g, mat, shadow, l: [] }).l.push([m, c]);
  (function add(i, up) {
    if (i.c === "SurfaceGui") { const t = i.kids.find((k) => k.Text); if (t && i.Enabled !== false) signs.push([up, t]); return; }
    if (i.CFrame && i.Size && !(i.Transparency >= 1)) { const [g, s] = shape(i), m = mat4(i.CFrame).multiply(new T.Matrix4().makeScale(...s)), c = rgb(i.Color), neon = i.Material === "Neon", clear = i.Transparency > 0;
      const mat = neon ? new T.MeshBasicMaterial() : new T.MeshLambertMaterial(); if (clear) Object.assign(mat, { transparent: true, opacity: 1 - i.Transparency, depthWrite: false }); put([g, neon, clear && i.Transparency.toFixed(1), !!i.CastShadow].join(), m, c, g, mat, i.CastShadow && !neon && !clear); }
    i.kids.forEach((k) => add(k, i.CFrame ? i : up));
  })(map);
  // Fűcsomók a réten, az utak között
  const blade = new T.BufferGeometry(), p = [], q = new T.Quaternion(), e = new T.Euler(); let seed = 1; const r = () => hash(seed++);
  for (let k = 0; k < 5; k++) { const a = k * 1.26, x = Math.cos(a), z = Math.sin(a); p.push(x * .1 - z * .07, 0, z * .1 + x * .07, x * .1 + z * .07, 0, z * .1 - x * .07, x * .42, .8 + (k % 3) * .22, z * .42); }
  blade.setAttribute("position", new T.Float32BufferAttribute(p, 3)); blade.setAttribute("normal", new T.Float32BufferAttribute(p.map((_, k) => k % 3 === 1 ? 1 : 0), 3)); const grass = new T.MeshLambertMaterial({ side: T.DoubleSide });
  for (let k = 0; k < 7000; k++) { const a = r() * 6.283, d = 30.5 + r() * 17, x = Math.cos(a) * d, z = Math.sin(a) * d; if (Math.min(Math.abs(x), Math.abs(z)) < 7) continue; const s = .5 + r() * .7; put("grass", new T.Matrix4().compose(new T.Vector3(x, .05, z), q.setFromEuler(e.set(0, r() * 6, 0)), new T.Vector3(s, s, s)), new T.Color(.1 + r() * .06, .42 + r() * .12, .09), blade, grass, false); }
  for (const { g, mat, shadow, l } of Object.values(heaps)) { const o = new T.InstancedMesh(G[g] ?? g, mat, l.length); l.forEach(([m, c], n) => { o.setMatrixAt(n, m); o.setColorAt(n, c); }); o.castShadow = !!shadow; o.receiveShadow = !mat.isMeshBasicMaterial; o.frustumCulled = false; world.add(o); }
  for (const [up, t] of signs) { const [w, h] = up.Size, c = document.createElement("canvas"); c.width = w * 40; c.height = h * 40; const x = c.getContext("2d"), rows = t.Text.split("\n"); let z = Math.min(t.TextSize ?? 60, c.height * .8 / rows.length); x.font = `700 ${z}px Fredoka`; const wide = Math.max(...rows.map((s) => x.measureText(s).width)); if (wide > c.width * .92) { z *= c.width * .92 / wide; x.font = `700 ${z}px Fredoka`; } x.fillStyle = `rgb(${t.TextColor3 ?? [255, 255, 255]})`; x.textAlign = "center"; x.textBaseline = "middle"; rows.forEach((s, n) => x.fillText(s, c.width / 2, c.height / 2 + (n - (rows.length - 1) / 2) * z * 1.1));
    const k = new T.CanvasTexture(c); k.colorSpace = T.SRGBColorSpace; const o = new T.Mesh(new T.PlaneGeometry(w, h).rotateY(Math.PI), new T.MeshBasicMaterial({ map: k, transparent: true })); o.matrix = mat4(up.CFrame).multiply(new T.Matrix4().makeTranslation(0, 0, -up.Size[2] / 2 - .03)); o.matrixAutoUpdate = false; world.add(o); }
};

// --- hörcsög: a darabok helye és a mozgásuk megegyezik a Rig.pose-éval
const rot = (r) => new T.Matrix4().set(r[0], r[1], r[2], 0, r[3], r[4], r[5], 0, r[6], r[7], r[8], 0, 0, 0, 0, 1);
function rig(kind, slot) {
  return made[kind + "/" + slot] ??= (() => { const g = new T.Group(); g.matrixAutoUpdate = false; world.add(g); hidden.push(g); const pieces = rigs[kind].map((p) => { const c = rgb(p.color), neon = p.material === "Neon"; const mat = neon ? new T.MeshBasicMaterial({ color: c.multiplyScalar(1.35) }) : /^(Eye|Nose)/.test(p.name) ? soft(c, false, 90) : p.material === "Metal" ? soft(c, false, 40) : soft(c, p.fur); const o = new T.Mesh(ballG, mat); o.matrixAutoUpdate = false; o.castShadow = !neon; o.receiveShadow = !neon && !/^(Eye|Glint|Spark)/.test(p.name); g.add(o); return { ...p, o, spin: rot(p.turn), c0: mat.color.clone() }; }); return { g, pieces }; })();
}
const ballG = new T.SphereGeometry(.5, 48, 32);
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
const MAX = 700, dots = new T.InstancedMesh(new T.SphereGeometry(.5, 14, 10), new T.MeshLambertMaterial({ emissive: 0x303030 }), MAX), rings = [...Array(3)].map(() => { const o = new T.Mesh(new T.TorusGeometry(1, .035, 8, 72).rotateX(Math.PI / 2), new T.MeshBasicMaterial({ transparent: true, depthWrite: false })); world.add(o); return o; });
dots.frustumCulled = false; dots.setColorAt(0, new T.Color()); world.add(dots);

extra.frame = (look, _, time) => {
  hidden.forEach((g) => (g.visible = false)); for (const p of Object.values(pantry)) { p.used = 0; p.l.forEach((g) => (g.visible = false)); }
  (look.pets ?? []).forEach((s, n) => { const blink = (time * .37 + n * .3) % 1 < .045 ? .08 : 1, breath = Math.sin(time * 2.2 + n) * .012; pose(rig(s.kind ?? 1, n), { ...s, eyes: Math.min(s.eyes ?? 1, blink), tall: (s.tall ?? 1) + breath, rainbow: s.kind === 4 ? time * 3 : undefined }); });
  for (const [kind, at, size, rx = 0, ry = 0] of look.foods ?? []) { const g = food(kind); g.position.set(...at); g.scale.setScalar(size); g.rotation.set(rx, ry, 0); }
  // Ételtorony a gyerekek hátán
  for (const [name, , , , o = {}] of look.put) if (o.bag) { const b = people[name].body, [kind, many] = o.bag; b.updateMatrixWorld(); for (let k = 0; k < many; k++) { const g = food(kind), sway = Math.sin((o.walk ?? time) * 1 - k * .35) * .035 * k; g.position.set(sway, .5 + k * .98, 1.15).applyMatrix4(b.matrixWorld); g.scale.setScalar(.62 * (o.size ?? 1)); g.quaternion.setFromRotationMatrix(b.matrixWorld); g.rotateY(k * .5); } }
  const m = new T.Matrix4(), c = new T.Color(), l = (look.dots ?? []).slice(0, MAX); l.forEach(([at, s, color], n) => { const [a, b, d] = Array.isArray(s) ? s : [s, s, s]; dots.setMatrixAt(n, m.makeScale(a, b, d).setPosition(...at)); dots.setColorAt(n, c.copy(hex(color))); }); dots.count = l.length; dots.visible = l.length > 0; dots.instanceMatrix.needsUpdate = dots.instanceColor.needsUpdate = true;
  rings.forEach((o, n) => { const r = look.rings?.[n]; o.visible = !!r; if (r) { o.position.set(...r[0]); o.scale.set(r[1], 5, r[1]); o.material.color.set(r[2]); o.material.opacity = r[3]; } });
  P.last.uniforms.edge.value.set(.74, .72, .8);
};
