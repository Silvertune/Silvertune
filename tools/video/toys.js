// A vidám játékok videóinak közös kellékei: puha felület, pálya a dumpból, golyók (konfetti, füst) és hullámok.
import { T, G, MOOD, P, hash, hex, mat4, material, rgb, shape, world } from "./stage.js";

MOOD.bright = { top: 0x1f86e8, low: 0xb4e0ff, cloud: 0xe8f6ff, a: 0xd4e6ff, b: 0xa8b483, ai: 1.5, sun: 0xffe6c4, si: 2.3, dir: [-58, 96, 66], fog: 0xb9e2ff, fd: .0006, gf: 0, star: 0, rim: 0xfff2d8, sh: [.97, .99, 1.05], hi: [1.04, .98, .95], lamp: 0 };
export const ballG = new T.SphereGeometry(.5, 48, 32);

// Puha felület: a széleken világosabb, mint a rövid szőr; a fur finom szálmintát is kap.
export function soft(color, fur, shine) {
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

export const r = () => hash(seed++); let seed = 1;
// tuft: egy fűcsomó helye [x, z], vagy false; surface: mintás felület (deszka, tégla, fű)
export function buildMap(map, tuft, many, surface) {
  const heaps = {}, signs = [], put = (key, m, c, g, mat, shadow) => (heaps[key] ??= { g, mat, shadow, l: [] }).l.push([m, c]);
  (function add(i, up) {
    if (i.c === "SurfaceGui") { const t = i.kids.find((k) => k.Text); if (t && i.Enabled !== false) signs.push([up, t]); return; }
    if (i.CFrame && i.Size && !(i.Transparency >= 1)) { const [g, s] = shape(i), m = mat4(i.CFrame).multiply(new T.Matrix4().makeScale(...s)), c = rgb(i.Color), neon = i.Material === "Neon", clear = i.Transparency > 0;
      const mat = neon ? new T.MeshBasicMaterial() : surface ? material(i.Material) : new T.MeshLambertMaterial(); if (clear) Object.assign(mat, { transparent: true, opacity: 1 - i.Transparency, depthWrite: false }); put([g, neon, surface && i.Material, clear && i.Transparency.toFixed(1), !!i.CastShadow].join(), m, c, g, mat, i.CastShadow && !neon && !clear); }
    i.kids.forEach((k) => add(k, i.CFrame ? i : up));
  })(map);
  // Fűcsomók a réten, az utak között
  const blade = new T.BufferGeometry(), p = [], q = new T.Quaternion(), e = new T.Euler();
  for (let k = 0; k < 5; k++) { const a = k * 1.26, x = Math.cos(a), z = Math.sin(a); p.push(x * .1 - z * .07, 0, z * .1 + x * .07, x * .1 + z * .07, 0, z * .1 - x * .07, x * .42, .8 + (k % 3) * .22, z * .42); }
  blade.setAttribute("position", new T.Float32BufferAttribute(p, 3)); blade.setAttribute("normal", new T.Float32BufferAttribute(p.map((_, k) => k % 3 === 1 ? 1 : 0), 3)); const grass = new T.MeshLambertMaterial({ side: T.DoubleSide });
  for (let k = 0; k < many; k++) { const at = tuft(); if (!at) continue; const [x, z] = at, s = .5 + r() * .7; put("grass", new T.Matrix4().compose(new T.Vector3(x, .05, z), q.setFromEuler(e.set(0, r() * 6, 0)), new T.Vector3(s, s, s)), new T.Color(.1 + r() * .06, .42 + r() * .12, .09), blade, grass, false); }
  for (const { g, mat, shadow, l } of Object.values(heaps)) { const o = new T.InstancedMesh(G[g] ?? g, mat, l.length); l.forEach(([m, c], n) => { o.setMatrixAt(n, m); o.setColorAt(n, c); }); o.castShadow = !!shadow; o.receiveShadow = !mat.isMeshBasicMaterial; o.frustumCulled = false; world.add(o); }
  for (const [up, t] of signs) { const [w, h] = up.Size, c = document.createElement("canvas"); c.width = w * 40; c.height = h * 40; const x = c.getContext("2d"), rows = t.Text.split("\n"); let z = Math.min(t.TextSize ?? 60, c.height * .8 / rows.length); x.font = `700 ${z}px Fredoka`; const wide = Math.max(...rows.map((s) => x.measureText(s).width)); if (wide > c.width * .92) { z *= c.width * .92 / wide; x.font = `700 ${z}px Fredoka`; } x.fillStyle = `rgb(${t.TextColor3 ?? [255, 255, 255]})`; x.textAlign = "center"; x.textBaseline = "middle"; rows.forEach((s, n) => x.fillText(s, c.width / 2, c.height / 2 + (n - (rows.length - 1) / 2) * z * 1.1));
    const k = new T.CanvasTexture(c); k.colorSpace = T.SRGBColorSpace; const o = new T.Mesh(new T.PlaneGeometry(w, h).rotateY(Math.PI), new T.MeshBasicMaterial({ map: k, transparent: true })); o.matrix = mat4(up.CFrame).multiply(new T.Matrix4().makeTranslation(0, 0, -up.Size[2] / 2 - .03)); o.matrixAutoUpdate = false; world.add(o); }
}

const MAX = 700, dots = new T.InstancedMesh(new T.SphereGeometry(.5, 14, 10), new T.MeshLambertMaterial({ emissive: 0x303030 }), MAX), rings = [...Array(3)].map(() => { const o = new T.Mesh(new T.TorusGeometry(1, .035, 8, 72).rotateX(Math.PI / 2), new T.MeshBasicMaterial({ transparent: true, depthWrite: false })); world.add(o); return o; });
dots.frustumCulled = false; dots.setColorAt(0, new T.Color()); world.add(dots);
export function effects(look) {
  const m = new T.Matrix4(), c = new T.Color(), l = (look.dots ?? []).slice(0, MAX); l.forEach(([at, s, color], n) => { const [a, b, d] = Array.isArray(s) ? s : [s, s, s]; dots.setMatrixAt(n, m.makeScale(a, b, d).setPosition(...at)); dots.setColorAt(n, c.copy(hex(color))); }); dots.count = l.length; dots.visible = l.length > 0; dots.instanceMatrix.needsUpdate = dots.instanceColor.needsUpdate = true;
  rings.forEach((o, n) => { const r = look.rings?.[n]; o.visible = !!r; if (r) { o.position.set(...r[0]); o.scale.set(r[1], 5, r[1]); o.material.color.set(r[2]); o.material.opacity = r[3]; } });
  P.last.uniforms.edge.value.set(.74, .72, .8);
}
