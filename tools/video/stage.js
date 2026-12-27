// A videók képi világa (böngészőben fut, a draft.mjs tölti be): a város a játék dumpjából épül, a szereplők,
// a növényzet, az égbolt, a köd, a fényudvar és a színezés itt készül. window.frame(look, t, mp) egy kész képet ad vissza.
import * as T from "three";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";

const rgb = (a) => new T.Color().setRGB(a[0] / 255, a[1] / 255, a[2] / 255, T.SRGBColorSpace), hex = (h) => new T.Color(h);
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
const mat4 = (c) => new T.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);

const NOISE = `
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float s=0.,a=.5; for(int i=0;i<4;i++){ s+=a*vn(p); p=p*2.03+17.; a*=.5; } return s; }`;
// Felületminták a világkoordinátákból, textúrafájl nélkül. u = vízszintes irány a falon.
const PATTERN = {
  WoodPlanks: "float r=vW.y/.72; float f=fract(r); k*=mix(.55,1.,smoothstep(0.,.13,f))*(.93+.14*h21(vec2(floor(r),3.)))*(1.05-.1*f)*(.94+.1*vn(vec2(u*1.2,vW.y*14.)));",
  Brick: "float r=floor(vW.y/.62); vec2 b=vec2(u/1.35+mod(r,2.)*.5,vW.y/.62); vec2 f=fract(b); float e=smoothstep(0.,.07,f.x)*smoothstep(0.,.13,f.y); k*=mix(.55,.82+.36*h21(floor(b)),e);",
  Slate: "float r=floor(vW.y/.42); vec2 b=vec2(u/1.05+mod(r,2.)*.5+h21(vec2(r))*.2,vW.y/.42); vec2 f=fract(b); k*=mix(.5,.78+.5*h21(floor(b)),smoothstep(0.,.07,f.x)*smoothstep(0.,.2,f.y));",
  Cobblestone: "vec2 p=(abs(vN.y)>.5?vW.xz:vec2(u,vW.y))*1.05; vec2 c=floor(p); float a=9.,b=9.,id=0.; for(int i=-1;i<2;i++)for(int j=-1;j<2;j++){ vec2 q=c+vec2(i,j); float d=length(q+.5+.36*(vec2(h21(q),h21(q+7.))*2.-1.)-p); if(d<a){b=a;a=d;id=h21(q+3.);}else b=min(b,d);} k*=mix(.5,.82+.32*id,smoothstep(.02,.16,b-a));",
  Grass: "k*=.62+.75*fbm(vW.xz*.22)*(.7+.6*vn(vW.xz*3.1));",
  Concrete: "k*=.8+.3*fbm(vW.xz*.5)+.1*(h21(floor(vW.xz*9.))-.5); vec2 cr=vW.xz*.16+fbm(vW.xz*.4)*1.3; k*=mix(.72,1.,smoothstep(0.,.018,abs(vn(cr)-.5)));",
  Wood: "k*=.82+.3*vn(vec2(u*9.,vW.y*1.1));",
};
function material(kind, extra = {}) {
  const m = new T.MeshLambertMaterial(extra); if (!PATTERN[kind]) return m;
  m.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace("#include <common>", "#include <common>\nvarying vec3 vW; varying vec3 vN;").replace("#include <project_vertex>", `#include <project_vertex>
      vec4 wp=vec4(transformed,1.); vec3 wn=objectNormal;
      #ifdef USE_INSTANCING
        wp=instanceMatrix*wp; mat3 iw=mat3(instanceMatrix); wn/=vec3(dot(iw[0],iw[0]),dot(iw[1],iw[1]),dot(iw[2],iw[2])); wn=iw*wn;
      #endif
      vW=(modelMatrix*wp).xyz; vN=normalize(mat3(modelMatrix)*wn);`);
    s.fragmentShader = s.fragmentShader.replace("#include <common>", "#include <common>\nvarying vec3 vW; varying vec3 vN;" + NOISE).replace("#include <color_fragment>", `#include <color_fragment>
      { float u=abs(vN.x)>.6?vW.z:vW.x; float k=1.; ${PATTERN[kind]} diffuseColor.rgb*=k; }`);
  };
  m.customProgramCacheKey = () => kind; return m;
}
const G = { box: new T.BoxGeometry(), ball: new T.SphereGeometry(.5, 26, 18), cyl: new T.CylinderGeometry(.5, .5, 1, 30).rotateZ(Math.PI / 2), wedge: (() => { const s = new T.Shape([[-.5, -.5], [.5, -.5], [.5, .5]].map((p) => new T.Vector2(...p))), g = new T.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false }); g.translate(0, 0, -.5); g.rotateY(-Math.PI / 2); return g; })() };
const shape = (i) => { const mesh = i.kids.find((k) => k.c === "SpecialMesh"); let s = i.Size, g = i.c === "WedgePart" ? "wedge" : i.Shape === "Cylinder" ? "cyl" : "box"; if (g === "cyl") { const d = Math.min(s[1], s[2]); s = [s[0], d, d]; } if (mesh) g = { Sphere: "ball", Cylinder: "cyl" }[mesh.MeshType]; return [g, s]; };

const world = new T.Scene(), cam = new T.PerspectiveCamera(60, 1, .15, 420);
const townLamps = {}, doors = {};

function buildTown(map) {
  const heaps = {}, signs = [], leaves = [], put = (key, m, c, g, mat, shadow) => (heaps[key] ??= { g, mat, shadow, l: [] }).l.push([m, c]);
  (function add(i, up, house) {
    if (/^House\d/.test(i.n)) house = i.n; if (/^Lamp\d/.test(i.n)) townLamps[i.n] = { at: i.kids.find((k) => k.n === "Bulb").CFrame.slice(0, 3) };
    if (i.c === "SurfaceGui") { const t = i.kids.find((k) => k.Text); if (t) signs.push([up, t]); return; }
    if (i.n === "Letter" || i.n === "Seal") return;
    if (i.CFrame && i.Transparency < 1) {
      let [g, s] = shape(i), kind = i.Material; const m = mat4(i.CFrame), c = rgb(i.Color), neon = kind === "Neon";
      if (i.n === "Leaves" || i.n === "Hedge") { leaves.push([i.n, m.clone(), s, c]); s = s.map((v) => v * .9); }
      m.multiply(new T.Matrix4().makeScale(...s));
      if (["Bulb", "Door", "DoorPanel", "Mailbox"].includes(i.n)) { const o = new T.Mesh(G[g], neon ? new T.MeshBasicMaterial() : material(i.n === "Door" ? "Wood" : "", { color: c })); o.matrix = m; o.matrixAutoUpdate = false; o.castShadow = o.receiveShadow = !neon; world.add(o); if (i.n === "Bulb") Object.values(townLamps).at(-1).bulb = o; else (doors[house] ??= []).push(o); }
      else { if (neon) c.multiplyScalar(i.n === "Window" ? 1.15 : 1.5); put([g, kind, !!i.CastShadow].join(), m, c, g, neon ? new T.MeshBasicMaterial() : material(kind), i.CastShadow && !neon); }
    } i.kids.forEach((k) => add(k, i.CFrame ? i : up, house));
  })(map);
  // Lomb és sövény: sok apró levél egy sötétebb mag körül
  const leaf = new T.PlaneGeometry(1, 1), dark = new T.Color();
  { const p = leaf.attributes.position; for (let v = 0; v < 4; v++) p.setZ(v, v % 3 ? .18 : -.1); leaf.computeVertexNormals(); }
  const leafMat = new T.MeshLambertMaterial({ side: T.DoubleSide }); let seed = 1; const r = () => hash(seed++), e = new T.Euler(), q = new T.Quaternion();
  for (const [n, at, s, c] of leaves) { const hedge = n === "Hedge", count = hedge ? 260 : 230;
    for (let k = 0; k < count; k++) { let v; if (hedge) { v = [r() - .5, r() - .5, r() - .5]; const a = Math.floor(r() * 3); v[a] = a === 1 ? .5 : v[a] < 0 ? -.5 : .5; } else { const y = r() * 2 - 1, a = r() * 6.283, w = Math.sqrt(1 - y * y); v = [w * Math.cos(a) * .48, y * .48, w * Math.sin(a) * .48]; }
      const z = hedge ? .5 + r() * .25 : 1 + r() * .8; e.set(r() * 6, r() * 6, r() * 6); const m = new T.Matrix4().compose(new T.Vector3(v[0] * s[0], v[1] * s[1], v[2] * s[2]).applyMatrix4(at), q.setFromEuler(e), new T.Vector3(z, z * .75, z));
      dark.copy(c).multiplyScalar(.6 + r() * .55 + v[1] * .5); dark.r *= .9 + r() * .4; put("leaf", m, dark.clone(), leaf, leafMat, true); } }
  // Fűcsomók mindenhol, ahol nincs út, járda vagy ház
  const blade = new T.BufferGeometry(); { const p = []; for (let k = 0; k < 5; k++) { const a = k * 1.26, x = Math.cos(a), z = Math.sin(a); p.push(x * .1 - z * .07, 0, z * .1 + x * .07, x * .1 + z * .07, 0, z * .1 - x * .07, x * .42, .8 + (k % 3) * .22, z * .42); } blade.setAttribute("position", new T.Float32BufferAttribute(p, 3)); blade.setAttribute("normal", new T.Float32BufferAttribute(p.map((_, k) => k % 3 === 1 ? 1 : 0), 3)); }
  for (let k = 0; k < 13000; k++) { const x = r() * 146 - 73, z = r() * 146 - 73, a = Math.abs(x), b = Math.abs(z), far = Math.max(a, b); if ((far > 35.6 && far < 56) || Math.hypot(x, z) < 21.4 || (far < 36 && Math.min(a, b) < 7.5) || (far > 54.6 && far < 69 && [-42, 0, 42].some((h) => Math.min(a, b) === Math.abs(b > a ? x : z) && Math.abs((b > a ? x : z) - h) < 8.6 || Math.abs(Math.abs(a > b ? z : x) - 21) < 8.6 && a > b))) continue;
    const s = .5 + r() * .8; put("grass", new T.Matrix4().compose(new T.Vector3(x, 0, z), q.setFromEuler(e.set(0, r() * 6, 0)), new T.Vector3(s, s * (.7 + r() * .6), s)), new T.Color(.075 + r() * .05, .15 + r() * .07, .07), blade, leafMat, false); }
  for (const { g, mat, shadow, l } of Object.values(heaps)) { const o = new T.InstancedMesh(G[g] ?? g, mat, l.length); l.forEach(([m, c], n) => { o.setMatrixAt(n, m); o.setColorAt(n, c); }); o.castShadow = !!shadow; o.receiveShadow = !mat.isMeshBasicMaterial; o.frustumCulled = false; world.add(o); }
  for (const [up, t] of signs) { const [w, h] = up.Size, c = document.createElement("canvas"); c.width = w * 60; c.height = h * 60; const x = c.getContext("2d"), z = t.TextSize * 1.5; x.font = `700 ${z}px Fredoka`; x.fillStyle = "#f0eae2"; x.textAlign = "center"; x.textBaseline = "middle"; wrap(x, t.Text, c.width * .92).forEach((q, n, a) => x.fillText(q, c.width / 2, c.height / 2 + (n - (a.length - 1) / 2) * z * 1.1));
    const k = new T.CanvasTexture(c); k.colorSpace = T.SRGBColorSpace; const o = new T.Mesh(new T.PlaneGeometry(w, h).rotateY(Math.PI), new T.MeshLambertMaterial({ map: k, transparent: true, emissive: 0x555555, emissiveMap: k })); o.matrix = mat4(up.CFrame).multiply(new T.Matrix4().makeTranslation(0, 0, -up.Size[2] / 2 - .02)); o.matrixAutoUpdate = false; world.add(o); }
}

// --- szereplők
const rb = (() => { const all = {}; return (w, h, d, r = .16) => all[[w, h, d, r]] ??= new RoundedBoxGeometry(w, h, d, 4, Math.min(r, w / 2.01, h / 2.01, d / 2.01)); })();
const solid = (c, opt) => new T.MeshLambertMaterial({ color: c, ...opt });
const people = {};
function mesh(up, g, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) { const o = new T.Mesh(g, m); o.position.set(x, y, z); o.rotation.set(rx, ry, rz); o.castShadow = o.receiveShadow = !m.isMeshBasicMaterial; up.add(o); return o; }
const arc = (r, a, w) => new T.TorusGeometry(r, w, 8, 18, a);
// style: hair = haj, wear = ruha
const STYLE = { N1: ["short", "raincoat"], N2: ["short", "overall"], N3: ["long", "dress"], N4: ["bun", "cardigan"], N5: ["side", "shirt"], N6: ["side", "tie"], N7: ["bun", "apron"], N8: ["long", "scarf"], N9: ["long", "cardigan"], N10: ["bun", "scarf"], N11: ["short", "raincoat"] };
function doll(name, skinC, shirtC, hairC) {
  const body = new T.Group(), head = new T.Group(), joints = {}, [hair, wear] = STYLE[name], skin = solid(skinC), shirt = solid(shirtC), hm = solid(hairC), ink = solid(0x15101c), white = solid(0xf4ede4), pants = solid(wear === "overall" ? 0x35507c : wear === "raincoat" ? 0x3d4a6b : 0x453f58), shoe = solid(wear === "raincoat" ? 0xb8323a : 0x2a2230), coat = wear === "raincoat" || wear === "dress";
  mesh(body, rb(1.86, 1.95, 1.02, .24), shirt, 0, .1, 0); mesh(body, rb(1.76, .42, .98, .16), coat ? shirt : pants, 0, -.92, 0); mesh(body, G.cyl, skin, 0, 1.12, 0, 0, 0, Math.PI / 2).scale.set(.4, .55, .55);
  if (coat) { const g = new T.CylinderGeometry(.92, 1.16, 1, 24, 1); mesh(body, g, shirt, 0, -1.12, 0).scale.set(1, 1, .64); }
  if (wear === "raincoat") { mesh(body, G.ball, shirt, 0, 1.02, .5).scale.set(1.6, .95, .9); for (let k = 0; k < 3; k++) mesh(body, G.ball, solid(0x7a4a1c), .1, .62 - k * .62, -.53).scale.set(.17, .17, .1); mesh(body, rb(.05, 2.2, .05, .02), solid(new T.Color(shirtC).multiplyScalar(.6)), -.06, -.15, -.52); }
  if (wear === "cardigan" || wear === "shirt" || wear === "tie") { for (const s of [-1, 1]) mesh(body, rb(.52, .2, .2, .07), white, s * .27, .98, -.45, .3, 0, s * .42); mesh(body, rb(.34, 1.6, .06, .03), white, 0, .15, -.5); if (wear !== "shirt") mesh(body, wear === "tie" ? rb(.22, 1.25, .08, .04) : rb(.06, 1.6, .05, .02), solid(wear === "tie" ? 0xa02c3c : 0x8a7a70), 0, .2, -.545); }
  if (wear === "overall") { mesh(body, rb(1.2, 1.05, .1, .05), pants, 0, -.25, -.5); for (const s of [-1, 1]) { mesh(body, rb(.26, 1.2, 1.12, .08), pants, s * .52, .55, 0); mesh(body, G.ball, solid(0xd8b45c), s * .5, .16, -.58).scale.set(.17, .17, .08); } }
  if (wear === "apron") { mesh(body, rb(1.35, 1.9, .08, .04), white, 0, -.4, -.53); mesh(body, rb(.7, .45, .05, .02), solid(0xd8c8bc), 0, -.6, -.59); }
  if (wear === "scarf") { mesh(body, rb(1.36, .42, 1.26, .2), solid(0xb84a3c), 0, 1.04, 0); mesh(body, rb(.36, .95, .16, .07), solid(0xb84a3c), .38, .6, -.55); }
  for (const s of [-1, 1]) {
    const arm = joints[s < 0 ? "Leftfalse" : "Rightfalse"] = new T.Group(); arm.position.y = .78; arm.userData.y = .78; body.add(arm); const x = s * 1.24;
    mesh(arm, rb(.68, 1.5, .74, .26), shirt, x, -.52, 0); mesh(arm, rb(.74, .24, .8, .1), wear === "raincoat" ? shirt : white, x, -1.2, 0); mesh(arm, rb(.56, .62, .6, .22), skin, x, -1.56, 0); mesh(arm, rb(.2, .36, .22, .09), skin, x - s * .3, -1.46, -.16, 0, 0, s * .4);
    const leg = joints[s < 0 ? "Lefttrue" : "Righttrue"] = new T.Group(); leg.position.y = -.95; body.add(leg);
    mesh(leg, rb(.8, 1.75, .84, .2), pants, s * .46, -.82, 0); mesh(leg, rb(.86, wear === "raincoat" ? .8 : .42, 1.2, .18), shoe, s * .46, wear === "raincoat" ? -1.65 : -1.84, -.13);
  }
  head.position.y = 1.05; body.add(head); const H = .78; mesh(head, rb(1.5, 1.42, 1.4, .36), skin, 0, H, 0); for (const s of [-1, 1]) mesh(head, G.ball, skin, s * .78, H - .06, .05).scale.set(.22, .36, .3); mesh(head, G.ball, skin, 0, H - .1, -.74).scale.set(.2, .17, .2);
  // haj
  mesh(head, rb(1.68, .62, 1.6, .28), hm, 0, H + .62, .06); mesh(head, rb(1.66, hair === "long" ? 1.9 : 1.15, .5, .2), hm, 0, hair === "long" ? H - .22 : H + .2, .62);
  for (const [x, w, h, z] of hair === "side" ? [[-.3, 1, .5, .2], [.45, .6, .3, -.12]] : [[-.52, .52, .42, .12], [0, .6, .34, -.08], [.52, .52, .44, -.14]]) mesh(head, rb(w, h, .26, .11), hm, x, H + .46, -.68, 0, 0, z);
  for (const s of [-1, 1]) mesh(head, rb(.28, hair === "long" ? 1.75 : .62, .8, .12), hm, s * .76, hair === "long" ? H - .12 : H + .32, .2);
  if (hair === "bun") mesh(head, G.ball, hm, 0, H + 1.08, .3).scale.set(.85, .75, .85);
  // arc
  const face = new T.Group(); face.position.set(0, H, -.7); head.add(face); const eyes = [], wides = [], brows = [], red = new T.MeshBasicMaterial({ color: hex(0xff2418).multiplyScalar(2.2) });
  for (const s of [-1, 1]) { const e = new T.Group(); e.position.set(s * .33, .1, 0); face.add(e); eyes.push(e); const b = mesh(e, G.ball, ink); b.scale.set(.23, .36, .1); const sp = mesh(e, G.ball, new T.MeshBasicMaterial({ color: 0xffffff }), -.045, .08, -.05); sp.scale.set(.075, .09, .03);
    const w = new T.Group(); w.position.set(s * .33, .12, 0); face.add(w); wides.push(w); mesh(w, G.ball, white).scale.set(.36, .44, .12); mesh(w, G.ball, ink, 0, 0, -.055).scale.set(.13, .16, .05); e.userData.mats = [b, ink, red];
    brows.push(mesh(face, rb(.36, .08, .08, .035), hm, s * .33, .4, -.02)); const ck = mesh(face, G.ball, solid(new T.Color(skinC).lerp(hex(0xe85a50), .4)), s * .52, -.17, .02); ck.scale.set(.25, .15, .06); }
  const mouthM = solid(0x6e2830), mouths = { smile: mesh(face, arc(.2, Math.PI * .8, .035), mouthM, 0, -.16, -.01, 0, 0, Math.PI * 1.1), flat: mesh(face, rb(.3, .06, .06, .028), mouthM, 0, -.3, -.01), scared: mesh(face, G.ball, mouthM, 0, -.32, 0), }; mouths.scared.scale.set(.2, .26, .08);
  const hairOnly = { eyes, wides, brows, mouths, face }; return { body, head, joints, scale: 1, tall: false, ...hairOnly };
}
function giant(m) {
  const body = new T.Group(), root = m.kids.find((k) => k.n === "HumanoidRootPart"), inv = mat4(root.CFrame).invert(), coat = m.kids.filter((k) => /Coat/.test(k.n) && k.CFrame), at = (k) => inv.clone().multiply(mat4(k.CFrame)), smiler = m.n === "Smiler";
  if (coat.length > 3) { const l = coat.map((k) => [at(k).elements[13], Math.max(k.Size[1], k.Size[2]) / 2, k]).sort((a, b) => a[0] - b[0]), pts = [[l[0][1] * 1.06, l[0][0] - .5], ...l.map(([y, r]) => [r, y]), [l.at(-1)[1] * .8, l.at(-1)[0] + .5], [.3, l.at(-1)[0] + .9]].map((p) => new T.Vector2(...p));
    const g = new T.LatheGeometry(pts, 48), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const a = Math.atan2(p.getZ(i), p.getX(i)), low = Math.max(0, (1.5 - p.getY(i)) / 5.5), f = 1 + Math.sin(a * 9) * .07 * low; p.setX(i, p.getX(i) * f); p.setZ(i, p.getZ(i) * f * .86); } g.computeVertexNormals(); mesh(body, g, solid(rgb(l[4][2].Color), { side: T.DoubleSide }));
    if (!smiler) for (const s of [-1, 1]) mesh(body, rb(.75, .95, .12, .05), solid(0x342c46), s * .42, 3.75, -1.02, -.12, 0, s * .5); }
  for (const k of m.kids) { if (!k.CFrame || k.Transparency >= 1 || (coat.length > 3 && coat.includes(k))) continue; const [g, s] = shape(k), neon = k.Material === "Neon", c = rgb(k.Color); let mt = neon ? new T.MeshBasicMaterial({ color: c.multiplyScalar(1.8) }) : solid(c);
    if (k.n === "Socket") mt = solid(0x07050a); const o = new T.Mesh(g === "box" ? rb(...s, .08) : G[g], mt), mm = at(k); if (g !== "box") mm.multiply(new T.Matrix4().makeScale(...s)); o.matrix = mm; o.matrixAutoUpdate = false; o.castShadow = !neon; o.receiveShadow = !neon; body.add(o);
    if (k.n === "Socket") { const e = at(k).elements; mesh(body, G.ball, new T.MeshBasicMaterial({ color: hex(0xffd9a0).multiplyScalar(2.4) }), e[12] * .98, e[13] - .02, e[14] - .1).scale.setScalar(.11); } }
  return { body, joints: {}, scale: root.Size[0] / 2, tall: true };
}

// --- fények
const ambient = new T.HemisphereLight(0xffffff, 0xffffff, 1), sun = new T.DirectionalLight(0xffffff, 1), rim = new T.DirectionalLight(0xffffff, .6); sun.castShadow = true; sun.shadow.mapSize.set(3072, 3072); Object.assign(sun.shadow.camera, { left: -46, right: 46, top: 46, bottom: -46, far: 260 }); sun.shadow.normalBias = .06; sun.shadow.radius = 3; world.add(ambient, sun, sun.target, rim, rim.target); const fill = new T.DirectionalLight(0xffe8dc, .5); world.add(fill, fill.target);
const glow = [...Array(4)].map(() => { const l = new T.PointLight(0xffb45e, 0, 34, 1.3); world.add(l); return l; }), spot = new T.SpotLight(0xffc878, 0, 60, .95, .4, .9); spot.castShadow = true; spot.shadow.mapSize.set(1024, 1024); spot.shadow.normalBias = .05; world.add(spot, spot.target);
// [ég fent, ég lent, felhő, környezeti fény fent, lent, erő, nap színe, erő, irány, köd színe, köd, talajköd, csillag, színezés: árnyék, fény]
const MOOD = {
  day: { top: 0x3f4a80, low: 0xf6a083, cloud: 0xffd0b0, a: 0xc8b8e0, b: 0x7a5a58, ai: 1.55, sun: 0xffb070, si: 3.1, dir: [-70, 40, 46], fog: 0xd99a92, fd: .0034, gf: .035, star: 0, rim: 0xff9a70, sh: [.98, .97, 1.08], hi: [1.07, 1.0, .92], lamp: .35 },
  dusk: { top: 0x1c1a46, low: 0xb4506c, cloud: 0x74456e, a: 0x9a8ad0, b: 0x4a3448, ai: 1.4, sun: 0xff7a62, si: 1.35, dir: [-70, 24, 34], fog: 0x594060, fd: .0055, gf: .1, star: .35, rim: 0xff6a8a, sh: [.94, .94, 1.12], hi: [1.08, .98, .94], lamp: 1 },
  night: { top: 0x050816, low: 0x24346a, cloud: 0x1a2650, a: 0x5a70c8, b: 0x1c2038, ai: 1.35, sun: 0x8fb0ff, si: 1.7, dir: [44, 60, 34], fog: 0x1c2a55, fd: .006, gf: .15, star: 1, rim: 0x7aa0ff, sh: [.86, .97, 1.2], hi: [1.08, 1.0, .9], lamp: 1.15 },
};

// --- utómunka: árnyékolás a sarkokban, köd és lámpafény a levegőben, ég, mélységélesség, fényudvar, színezés
const VS = "varying vec2 uv0; void main(){ uv0=uv; gl_Position=vec4(position.xy,0.,1.); }", quad = new T.Mesh(new T.PlaneGeometry(2, 2)), flat = new T.Scene(), eye = new T.Camera(); quad.frustumCulled = false; flat.add(quad);
const pass = (fs, u) => new T.ShaderMaterial({ vertexShader: VS, fragmentShader: "varying vec2 uv0;\n" + fs, uniforms: Object.fromEntries(Object.entries(u).map(([k, v]) => [k, { value: v }])), depthTest: false, depthWrite: false, toneMapped: false });
const POS = "uniform sampler2D dep; uniform mat4 inv; uniform vec3 eye; vec3 at(vec2 u,float d){ vec4 p=inv*vec4(vec3(u,d)*2.-1.,1.); return p.xyz/p.w; }";
let gl, main, half, soft, softB, tiny, tinyB, P, W, H, w, h, page, x;
function init(size, res) {
  [W, H] = size; w = Math.round(W * res / 2) * 2; h = Math.round(H * res / 2) * 2; gl = new T.WebGLRenderer({ preserveDrawingBuffer: true }); gl.setSize(w, h); gl.shadowMap.enabled = true; gl.shadowMap.type = T.PCFShadowMap; gl.toneMapping = T.NoToneMapping;
  const rt = (a, b, o = {}) => new T.WebGLRenderTarget(Math.ceil(a), Math.ceil(b), { type: T.HalfFloatType, ...o }); main = rt(w, h, { samples: 4, depthTexture: new T.DepthTexture(w, h, T.FloatType) }); half = rt(w / 2, h / 2); soft = rt(w / 2, h / 2); softB = rt(w / 2, h / 2); tiny = rt(w / 5, h / 5); tinyB = rt(w / 5, h / 5);
  P = {
    half: pass(POS + NOISE + `uniform mat4 vp; uniform vec4 lights[18]; uniform int count; uniform vec3 glowC; uniform float air; uniform vec2 px;
      void main(){ float d=texture2D(dep,uv0).x; vec3 p=at(uv0,d); vec3 v=p-eye; float L=min(length(v),55.); v=normalize(v); float ao=1.;
        if(d<1.){ vec3 a=at(uv0+vec2(px.x,0.),texture2D(dep,uv0+vec2(px.x,0.)).x)-p,a2=p-at(uv0-vec2(px.x,0.),texture2D(dep,uv0-vec2(px.x,0.)).x); vec3 b=at(uv0+vec2(0.,px.y),texture2D(dep,uv0+vec2(0.,px.y)).x)-p,b2=p-at(uv0-vec2(0.,px.y),texture2D(dep,uv0-vec2(0.,px.y)).x);
          if(dot(a2,a2)<dot(a,a))a=a2; if(dot(b2,b2)<dot(b,b))b=b2; vec3 n=normalize(cross(a,b)); float o=0.,z=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))));
          for(int i=0;i<10;i++){ float f=(float(i)+z)/10.,g=float(i)*2.4+z*6.283; vec3 r=vec3(cos(g)*sqrt(1.-f*f),sin(g)*sqrt(1.-f*f),f*2.-1.); if(dot(r,n)<0.)r=-r; vec3 q=p+n*.03+r*(.15+1.25*fract(f*3.7+z)); vec4 c=vp*vec4(q,1.); vec2 u=c.xy/c.w*.5+.5; vec3 s=at(u,texture2D(dep,u).x); float gap=length(q-eye)-length(s-eye); o+=step(.03,gap)*smoothstep(2.6,.6,gap); }
          ao=1.-o/10.; }
        vec3 s=vec3(0.); for(int i=0;i<18;i++){ if(i>=count)break; vec3 q=eye-lights[i].xyz; float b=dot(v,q),c=sqrt(max(dot(q,q)-b*b,.25)); s+=glowC*lights[i].w*(atan((L+b)/c)-atan(b/c))/c; }
        gl_FragColor=vec4(s*air,ao); }`, { dep: main.depthTexture, inv: cam.projectionMatrix.clone(), eye: cam.position, vp: cam.projectionMatrix.clone(), lights: [...Array(18)].map(() => new T.Vector4()), count: 0, glowC: hex(0xffb060), air: .1, px: new T.Vector2(1 / w, 1 / h) }),
    blur: pass("uniform sampler2D t; uniform vec2 dir; uniform float cut; void main(){ vec3 s=vec3(0.); float k=0.; for(int i=-5;i<=5;i++){ float g=exp(-float(i*i)/11.); vec3 c=texture2D(t,uv0+dir*float(i)).rgb; if(cut>0.)c=min(max(c-cut,0.),vec3(4.)); s+=c*g; k+=g; } gl_FragColor=vec4(s/k,1.); }", { t: null, dir: new T.Vector2(), cut: 0 }),
    last: pass(POS + NOISE + `uniform sampler2D t,hf,sf,bl; uniform vec2 px; uniform vec3 top,low,cloud,fog,sh,hi,edge; uniform float fd,gf,star,focus,time,red; 
      vec3 sky(vec3 v){ float y=clamp(v.y,-.2,1.); vec3 c=mix(low,top,smoothstep(-.02,.62,y)); vec2 q=v.xz/(abs(v.y)+.18); float f=fbm(q*1.5+vec2(time*.012,0.)); c=mix(c,cloud,smoothstep(.45,.8,f)*.6*smoothstep(.0,.25,y));
        vec2 g=vec2(atan(v.x,-v.z)*42.,asin(clamp(v.y,-1.,1.))*42.),i=floor(g); float r=h21(i); vec2 o=fract(g)-.5-(vec2(h21(i+3.),h21(i+9.))-.5)*.7; c+=star*step(.9,r)*smoothstep(.085,.0,length(o))*(.6+.4*sin(time*2.+r*90.))*smoothstep(.05,.3,y)*(1.-smoothstep(.4,.7,f))*1.6;
        vec3 m=normalize(vec3(.3,.5,-.8)); float a=dot(v,m); if(star>.5){ float disc=smoothstep(.99855,.99885,a); vec2 u=(v.xy-m.xy)*60.; c=mix(c,vec3(1.5,1.55,1.7)*(.75+.35*fbm(u)),disc); c+=vec3(.25,.33,.6)*pow(max(a,0.),90.)*.6; } return c; }
      void main(){ float d=texture2D(dep,uv0).x; vec3 p=at(uv0,d),v=p-eye; float L=length(v); v/=L; vec4 k=vec4(0.); for(int i=0;i<4;i++)for(int j=0;j<4;j++)k+=texture2D(hf,uv0+(vec2(i,j)-1.5)*px*2.); k/=16.;
        vec3 c=texture2D(t,uv0).rgb; float far=d<1.?smoothstep(focus*1.25+4.,focus*3.6+22.,L):0.; c=mix(c,texture2D(sf,uv0).rgb,far*.9);
        if(d<1.){ c*=mix(1.,pow(k.a,1.5),.85); float f=1.-exp(-max(L-13.,0.)*fd); float dy=v.y*L; float g=gf*.1*exp(-max(eye.y,0.)*.28)*(abs(dy)>.01?(1.-exp(-dy*.28))/(dy*.28):1.)*max(L-9.,0.); g*=.55+.9*fbm(p.xz*.07+time*.05); f=1.-(1.-f)*exp(-max(g,0.)); c=mix(c,fog,clamp(f,0.,.94)); } else c=mix(sky(v),fog,exp(-max(v.y,0.)*9.)*.75);
        c+=k.rgb*(d<1.?1.:.3)+texture2D(bl,uv0).rgb*.55; c=max(c*1.2-.012,0.); c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); float l=dot(c,vec3(.3,.59,.11)); c*=mix(sh,hi,smoothstep(.05,.65,l)); c=mix(vec3(l),c,1.07); c=mix(c,c*c*(3.-2.*c),.18); vec2 q=uv0-.5; float e=smoothstep(.32,.82,length(q*vec2(.86,1.))); c=mix(c,c*edge,e); c=mix(c,vec3(.22,0.,.02)*(l+.35),red*e*.8);
        c=pow(clamp(c,0.,1.),vec3(1./2.2)); c+=(h21(gl_FragCoord.xy+fract(time)*91.)-.5)*.028; gl_FragColor=vec4(c,1.); }`, { t: main.texture, hf: half.texture, sf: soft.texture, bl: tiny.texture, dep: main.depthTexture, inv: cam.projectionMatrix.clone(), eye: cam.position, px: new T.Vector2(1 / w, 1 / h), top: hex(0), low: hex(0), cloud: hex(0), fog: hex(0), sh: new T.Vector3(), hi: new T.Vector3(), edge: new T.Vector3(.28, .24, .36), fd: 0, gf: 0, star: 0, focus: 10, time: 0, red: 0 }),
  };
  page = document.createElement("canvas"); page.width = W; page.height = H; x = page.getContext("2d"); x.imageSmoothingQuality = "high";
}
const run = (m, to) => { quad.material = m; gl.setRenderTarget(to); gl.render(flat, eye); }, blur = (from, a, b, sx, sy, cut) => { const u = P.blur.uniforms; u.t.value = from; u.dir.value.set(sx, 0); u.cut.value = cut; run(P.blur, b); u.t.value = b.texture; u.dir.value.set(0, sy); u.cut.value = 0; run(P.blur, a); };

// --- feliratok
function wrap(c, s, max) { const rows = [""]; for (const q of s.split(" ")) { const n = (rows.at(-1) + " " + q).trim(); if (c.measureText(n).width > max && rows.at(-1)) rows.push(q); else rows[rows.length - 1] = n; } return rows; }
function text(s, y, size, color, spoken = -1, accent = "#ffd166") {
  x.font = `700 ${size}px Fredoka`; x.textAlign = "left"; x.textBaseline = "middle"; x.lineJoin = "round"; let n = 0; const rows = wrap(x, s, W * .84), gap = x.measureText(" ").width;
  rows.forEach((r, k) => { const v = y + (k - (rows.length - 1) / 2) * size * 1.16; let u = W / 2 - x.measureText(r).width / 2; for (const q of r.split(" ")) { const on = n === spoken, l = x.measureText(q).width; x.save(); x.translate(u + l / 2, v); if (on) x.scale(1.07, 1.07); x.shadowColor = "rgba(0,0,0,.6)"; x.shadowBlur = size * .22; x.shadowOffsetY = size * .07; x.lineWidth = size * .2; x.strokeStyle = "#140c1c"; x.strokeText(q, -l / 2, 0); x.shadowColor = "transparent"; x.fillStyle = on ? accent : color; x.fillText(q, -l / 2, 0); x.restore(); u += l + gap; n++; } });
}

// Más játék színpada (hamster-stage.js) ezekből építkezik; az extra.build a várost, az extra.frame a képkockát egészíti ki.
export { T, G, MOOD, P, hash, hex, mat4, material, mesh, people, rb, rgb, shape, solid, world };
export const extra = {};
export { cam, W, H };
window.stage = ({ map, giants = {}, dolls, size, res, ...rest }) => {
  init(size, res); const from = world.children.length; (extra.build ?? buildTown)(map, rest); town = world.children.slice(from); for (const [n, a] of Object.entries(dolls)) people[n] = doll(n, ...a.map((c) => typeof c === "number" ? hex(c) : rgb(c))); for (const [n, m] of Object.entries(giants)) people[n] = giant(m);
  for (const p of Object.values(people)) { p.body.visible = false; world.add(p.body); }
};
let bouquet, mud, town = [];
window.frame = (look, t, time) => {
  const m = MOOD[look.mood], u = P.last.uniforms, [p, q, fov] = look.cam, id = (n) => +n.slice(1) || 5;
  // enyhe kézikamera-mozgás
  const lamps = extra.set?.(look, town, time) ?? townLamps;
  const sway = look.still ? 0 : .045; cam.position.set(p[0] + Math.sin(time * 1.1) * sway, p[1] + Math.sin(time * 1.7 + 1) * sway, p[2]); cam.up.set(look.roll ?? 0, look.flip ? -1 : 1, 0); cam.lookAt(q[0] + Math.sin(time * .9 + 2) * sway, q[1] + Math.cos(time * 1.3) * sway, q[2]); cam.fov = (fov ?? 60) * (W < H ? 1.18 : 1); cam.aspect = W / H; cam.updateProjectionMatrix(); cam.updateMatrixWorld();
  ambient.color.set(m.a); ambient.groundColor.set(m.b); ambient.intensity = m.ai; sun.color.set(m.sun); sun.intensity = m.si; sun.target.position.set(q[0], 0, q[2]); sun.position.set(q[0] + m.dir[0], m.dir[1], q[2] + m.dir[2]); rim.color.set(m.rim); rim.intensity = m.si * .45; rim.target.position.copy(sun.target.position); rim.position.set(q[0] + 30, 22, q[2] - 40);
  fill.position.copy(cam.position); fill.position.y += 3; fill.target.position.set(...q); fill.intensity = m.fill ?? { day: .45, dusk: .75, night: .7 }[look.mood] ?? .5; const span = look.span ?? 46; if (sun.shadow.camera.right !== span) { Object.assign(sun.shadow.camera, { left: -span, right: span, top: span, bottom: -span, far: 260 + span * 2 }); sun.shadow.camera.updateProjectionMatrix(); }
  for (const a of Object.values(people)) a.body.visible = false;
  for (const [name, a, b, deg, o = {}] of look.put) {
    const k = people[name], s = o.size ?? 1, i = id(name), bob = o.walk ? Math.abs(Math.sin(o.walk)) * .12 : Math.sin(time * 2 + i) * .012; k.body.visible = true; k.body.position.set(a, ((k.tall ? 4 : 3) * k.scale + bob) * s + (o.y ?? 0), b); k.body.rotation.order = "YXZ"; k.body.rotation.set(o.lean ?? 0, deg * Math.PI / 180, o.flip ? Math.PI : 0); k.body.scale.setScalar(s); if (k.tall) { k.body.rotation.z += Math.sin((o.walk ?? time * 1.2) * .5) * .03; continue; }
    const w = o.walk ? Math.sin(o.walk) * .7 : 0; k.head.rotation.set(o.nod ?? 0, 0, o.walk ? 0 : Math.sin(time * .8 + i * 2) * .035);
    const face = o.face ?? (name === "N1" ? m.face ?? { day: "smile", dusk: "flat", night: "scared" }[look.mood] : "smile"), wide = face === "scared", blink = (time * .31 + hash(i)) % 1 < .035 ? .12 : 1; k.face.visible = face !== "none";
    k.eyes.forEach((e, n) => { e.visible = !wide; e.scale.set(1, blink, 1); const [ball, ink, red] = e.userData.mats; ball.material = face === "red" ? red : ink; k.wides[n].visible = wide; k.wides[n].scale.set(1, blink, 1); const side = n ? 1 : -1; k.brows[n].rotation.z = side * (wide ? -.35 : face === "flat" ? -.12 : 0); k.brows[n].position.y = wide ? .47 : .39; });
    for (const [n, o2] of Object.entries(k.mouths)) o2.visible = n === (k.mouths[face] ? face : "smile");
    for (const [n, j] of Object.entries(k.joints)) { const left = n.startsWith("Left"), leg = n.endsWith("true"), side = left ? 1 : -1; if (leg) { j.rotation.x = w * side; continue; } const up = !left && o.wave !== undefined, z = up ? -.25 + Math.sin(o.wave * 9) * .3 : left ? -.05 : .05, sx = 1.24 * -side; j.rotation.order = "ZYX"; j.rotation.x = up ? Math.PI : !left && o.point ? 1.5 : -w * side * .8; j.rotation.z = z; const c = up ? sx : sx * .7; j.position.set(c * (1 - Math.cos(z)), j.userData.y - c * Math.sin(z), 0); }
  }
  extra.frame?.(look, t, time);
  // sáros csizma: mud = [x, z], a szereplő helye
  if (look.mud && !mud) { mud = new T.Group(); const m = solid(0x4a2f1c); for (const s of [-1, 1]) { for (let n = 0; n < 16; n++) { const a = hash(n + s * 40), b = hash(n + 7 + s * 40), c = hash(n + 19 + s * 40); mesh(mud, G.ball, m, s * .46 + (a - .5) * .85, .12 + b * b * .75, .7 + (.5 - b) * .12).scale.set(.18 + c * .26, .14 + a * .2, .16); } }
    world.add(mud); }
  if (mud) { mud.visible = !!look.mud; if (look.mud) mud.position.set(look.mud[0], 0, look.mud[1]); }
  // csokor az ajtó előtt: flowers = [x, y, z]
  if (look.flowers && !bouquet) { bouquet = new T.Group(); mesh(bouquet, G.cone ?? new T.ConeGeometry(.5, 1.5, 20), solid(0xf0e4d0), 0, .1, 0, Math.PI, 0, 0); for (let n = 0; n < 9; n++) { const a = n * 2.4, d = .13 * Math.sqrt(n) * 1.5; mesh(bouquet, G.ball, solid([0xe83a4c, 0xffffff, 0xf0a0c0][n % 3]), Math.cos(a) * d, 1 + .2 * hash(n), Math.sin(a) * d).scale.setScalar(.42); mesh(bouquet, G.ball, solid(0x3c7a44), Math.cos(a + 1) * d * 1.3, .82, Math.sin(a + 1) * d * 1.3).scale.setScalar(.3); } bouquet.rotation.x = -.35; world.add(bouquet); }
  if (bouquet) { bouquet.visible = !!look.flowers; if (look.flowers) bouquet.position.set(...look.flowers); }
  const lit = Object.entries(lamps).filter(([n]) => look.lamps === "all" || look.lamps?.includes(n)); for (const [n, l] of Object.entries(lamps)) l.bulb.material.color.set(lit.some(([k]) => k === n) ? 0xffc873 : 0x2c2a38).multiplyScalar(lit.some(([k]) => k === n) ? 2.2 : 1);
  const more = look.lights ?? [], near = lit.map(([, l]) => l.at).concat(more).sort((a, b) => Math.hypot(a[0] - q[0], a[2] - q[2]) - Math.hypot(b[0] - q[0], b[2] - q[2])); glow.forEach((l, i) => { const n = near[i]; l.intensity = n ? (more.includes(n) ? 26 : 42) * m.lamp : 0; if (n) l.position.set(n[0], n[1] - 1.6, n[2]); });
  if (look.spot) { spot.intensity = 420; spot.position.set(...look.spot); spot.target.position.set(look.spot[0], 0, look.spot[2] + .01); } else spot.intensity = 0;
  for (const [k, l] of Object.entries(doors)) for (const o of l) { o.userData.c ??= o.material.color.clone(); o.material.color.copy(o.userData.c); if (look.doors?.[k]) o.material.color.set(look.doors[k]).multiplyScalar(o === l[0] ? 1 : .75); }
  gl.setRenderTarget(main); gl.setClearColor(0, 1); gl.render(world, cam);
  const hu = P.half.uniforms, vp = new T.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse); hu.vp.value.copy(vp); hu.inv.value.copy(vp).invert(); u.inv.value.copy(hu.inv.value); const lanterns = look.put.filter(([n]) => n === "Warden").map(([, a, b, , o = {}]) => [a, 1 * (o.size ?? 1), b]), air = lit.map(([, l]) => l.at).slice(0, 18); hu.count.value = air.length; air.forEach((a, i) => hu.lights.value[i].set(...a, 1)); hu.air.value = .085 * m.lamp; run(P.half, half);
  blur(main.texture, soft, softB, 1.7 / w, 1.7 / h, 0); blur(soft.texture, tiny, tinyB, 6 / w, 6 / h, .8);
  for (const k of ["top", "low", "cloud", "fog"]) u[k].value.set(m[k]); u.sh.value.set(...m.sh); u.hi.value.set(...m.hi); u.fd.value = m.fd; u.gf.value = m.gf; u.star.value = m.star; u.focus.value = Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]); u.time.value = time; u.red.value = look.red ? 1 : 0; run(P.last, null);
  x.drawImage(gl.domElement, 0, 0, W, H); const z = Math.min(W, H) / 720;
  if (!look.alt) return finish(look, time, z);
  // második nyelv ugyanarra a képre: [eredeti, másik]
  const one = finish(look, time, z); x.drawImage(gl.domElement, 0, 0, W, H); return [one, finish({ ...look, ...look.alt }, time, z)];
};
function finish(look, time, z) {
  extra.overlay?.(x, look, time);
  if (look.fade) { x.fillStyle = `rgba(6,3,10,${look.fade})`; x.fillRect(0, 0, W, H); }
  if (look.title) { const [name, size, y] = extra.title ?? ["WRONGWICK", 112, .222]; text(name, H * .115, size * z, "#ffce6e"); text("play it on Roblox", H * y, 50 * z, "#ffffff"); }
  for (const [s, y, size, color] of look.words ?? []) text(s, H * y, size, color);
  if (look.cap) text(look.cap, H * (look.title ? .93 : .74), 58 * z * (1 + .1 * Math.max(0, 1 - look.capAge / .12)), look.hot ? "#ff7a78" : "#ffffff", look.word ?? -1, look.hot ? "#ffffff" : "#ffd166");
  return page.toDataURL("image/jpeg", .95);
}
