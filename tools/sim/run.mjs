// Végigjátssza a játékot Studio nélkül: ál-Roblox környezetben futtatja a src/ szkripteket,
// és egy bot odasétál minden aktív tárgyhoz, valódi falakkal és útkereséssel.
//   node tools/sim/run.mjs [--seed N] [--players N] [--chapters N] [--verbose]
// Amit NEM ellenőriz: látvány, hangok, a Roblox valódi fizikája és hálózata.
import { readFileSync, readdirSync, writeFileSync } from "node:fs";
import { compile } from "./luau.mjs";

const arg = (n, d) => { const i = process.argv.indexOf("--" + n); return i < 0 ? d : Number(process.argv[i + 1]); };
const VERBOSE = process.argv.includes("--verbose");
// --game town: a Wrongwick játék (town/src), saját botokkal (town.mjs)
const GAME = process.argv.includes("--game") ? process.argv[process.argv.indexOf("--game") + 1] : ""; let hooks = null;
const ROOT = new URL(GAME ? `../../${GAME}/src/` : "../../src/", import.meta.url).pathname;
let seed = arg("seed", 1); const random = () => (seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648;
const PLAYERS = arg("players", 1), GOAL = arg("chapters", 3), START = arg("start", 1), CHOICE = arg("choice", 0);

let now = 0, current = "?"; const errors = [], warnings = [], enums = new Set(), stats = { caught: 0, spotted: 0, hid: 0, turns: 0, huntTime: 0 };
const err = (m, line) => { throw new Error(`${current}:${line ?? "?"}: ${m}`); };

// --- értékek ---------------------------------------------------------------
class Table { constructor() { this.m = new Map(); this.meta = null; } }
class V3 { constructor(x = 0, y = 0, z = 0) { this.X = x; this.Y = y; this.Z = z; if ([x, y, z].some((n) => typeof n !== "number" || Number.isNaN(n))) throw new Error("Vector3: nem szám"); }
  get Magnitude() { return Math.hypot(this.X, this.Y, this.Z); } get Unit() { return this.mul(1 / this.Magnitude); }
  add(o) { return new V3(this.X + o.X, this.Y + o.Y, this.Z + o.Z); } mul(k) { return new V3(this.X * k, this.Y * k, this.Z * k); }
  *Dot(o) { return [this.X * o.X + this.Y * o.Y + this.Z * o.Z]; } }
// CFrame: hely és 3x3-as forgatás (soronként); a karakterek a -Z irányba néznek.
const ID = [1, 0, 0, 0, 1, 0, 0, 0, 1];
class CF { constructor(pos = new V3(), look = null) { this.Position = pos; this.m = ID;
    if (look) { const h = Math.hypot(look.X, look.Z), y = look.Y; if (h > 1e-6) { const x = look.X / h, z = look.Z / h; this.m = [-z, -x * y, -x, 0, h, -y, x, -z * y, -z]; } } }
  static of(pos, m) { const c = new CF(pos); c.m = m; return c; }
  get LookVector() { return new V3(-this.m[2], -this.m[5], -this.m[8]); }
  rot(v) { const m = this.m; if (m === ID) return v; return new V3(m[0] * v.X + m[1] * v.Y + m[2] * v.Z, m[3] * v.X + m[4] * v.Y + m[5] * v.Z, m[6] * v.X + m[7] * v.Y + m[8] * v.Z); }
  mul(o) { const a = this.m, b = o.m; return CF.of(this.Position.add(this.rot(o.Position)), a === ID ? b : b === ID ? a : [0, 1, 2, 3, 4, 5, 6, 7, 8].map((i) => { const y = i - i % 3, x = i % 3; return a[y] * b[x] + a[y + 1] * b[x + 3] + a[y + 2] * b[x + 6]; })); }
  inv() { const m = this.m, t = CF.of(new V3(), [m[0], m[3], m[6], m[1], m[4], m[7], m[2], m[5], m[8]]); t.Position = t.rot(this.Position).mul(-1); return t; }
  static angles(x, y, z) { const c = Math.cos, n = Math.sin; const q = (m) => CF.of(new V3(), m); return q([1, 0, 0, 0, c(x), -n(x), 0, n(x), c(x)]).mul(q([c(y), 0, n(y), 0, 1, 0, -n(y), 0, c(y)])).mul(q([c(z), -n(z), 0, n(z), c(z), 0, 0, 0, 1])); } }
class Val { constructor(kind, a) { this.kind = kind; Object.assign(this, a); } }
class EnumItem { constructor(n) { this.Name = n; } }
Object.defineProperty(EnumItem.prototype, "short", { get() { return this.Name.split(".")[1]; } }); const enumCache = {}; const enumItem = (n) => (enums.add(n), enumCache[n] ??= new EnumItem(n));

// --- példányok: osztályonként a megengedett tulajdonságok, hogy az elgépelés kiderüljön ---
const GUI = "AnchorPoint Position Size BackgroundColor3 BackgroundTransparency BorderSizePixel Visible ZIndex AutomaticSize Rotation", TXT = GUI + " Font Text TextSize TextScaled TextColor3 TextTransparency TextStrokeTransparency TextWrapped TextXAlignment TextYAlignment MaxVisibleGraphemes";
const PART = "Anchored Size Position CFrame Color Material TopSurface BottomSurface CanCollide CanTouch CanQuery Massless Transparency LocalTransparencyModifier AssemblyLinearVelocity CastShadow";
const CLASSES = {
  Folder: "", IntValue: "Value", SurfaceGui: "Face PixelsPerStud SizingMode Enabled", Model: "PrimaryPart", Part: PART + " Shape", SpawnLocation: PART + " Neutral Duration", WedgePart: PART, PointLight: "Range Brightness Color Enabled Shadows", SurfaceLight: "Range Brightness Color Enabled Shadows Face Angle", SpecialMesh: "MeshType Scale", Highlight: "FillColor FillTransparency OutlineColor", BloomEffect: "Intensity Size Threshold", Atmosphere: "Density Offset Color Decay Glare Haze", SunRaysEffect: "Intensity Spread", ParticleEmitter: "Texture Color Size Transparency Lifetime Rate Speed SpreadAngle Rotation RotSpeed LightEmission Acceleration LockedToPart Enabled Drag", UIGradient: "Color Transparency Rotation", ProximityPrompt: "ActionText ObjectText HoldDuration MaxActivationDistance RequiresLineOfSight Enabled",
  WeldConstraint: "Part0 Part1", Weld: "Part0 Part1 C0 C1", Attachment: "Position", Trail: "Attachment0 Attachment1 Color Transparency Lifetime LightEmission", ScrollingFrame: GUI + " CanvasSize ScrollBarThickness", Humanoid: "PlatformStand WalkSpeed Health DisplayName RigType HipHeight RequiresNeck BreakJointsOnDeath AutomaticScalingEnabled DisplayDistanceType NameDisplayDistance", Animator: "", Animation: "AnimationId", BindableEvent: "", RemoteEvent: "", Decal: "",
  HumanoidDescription: "HeadColor LeftArmColor RightArmColor TorsoColor LeftLegColor RightLegColor WidthScale DepthScale HeightScale HeadScale HairAccessory Face Shirt Pants", ColorCorrectionEffect: "Saturation Contrast TintColor",
  DataStore: "", BillboardGui: "Enabled Size StudsOffset StudsOffsetWorldSpace MaxDistance AlwaysOnTop", ScreenGui: "DisplayOrder Enabled ResetOnSpawn IgnoreGuiInset ZIndexBehavior", Frame: GUI, TextLabel: TXT, TextButton: TXT + " Modal", UICorner: "CornerRadius", UIScale: "Scale", Camera: "ViewportSize CFrame", UIStroke: "Color Thickness Transparency ApplyStrokeMode", UIPadding: "PaddingLeft PaddingRight PaddingTop PaddingBottom",
  Sound: "SoundId Looped Volume PlaybackSpeed RollOffMinDistance RollOffMaxDistance IsPlaying", Player: "Character CameraMode DisplayName UserId", PlayerGui: "",
  Lighting: "ClockTime Brightness Ambient OutdoorAmbient FogColor FogStart FogEnd ExposureCompensation GeographicLatitude LightingStyle PrioritizeLightingQuality GlobalShadows ShadowSoftness ColorShift_Top EnvironmentDiffuseScale EnvironmentSpecularScale", Workspace: "CurrentCamera", Script: "", Service: "LocalPlayer SelectedObject GamepadEnabled TouchEnabled KeyboardEnabled",
};
const EVENTS = { ProximityPrompt: ["Triggered", "PromptButtonHoldBegan"], BindableEvent: ["Event"], RemoteEvent: ["OnServerEvent", "OnClientEvent"], Player: ["CharacterAdded", "CharacterAppearanceLoaded"], Humanoid: ["Running"], TextButton: ["Activated"], Service: ["PlayerAdded", "PlayerRemoving", "InputBegan"] };
const DEFAULTS = { Transparency: 0, CanCollide: true, CanQuery: true, CastShadow: true, Enabled: true, Brightness: 1, Health: 100, WalkSpeed: 16, IsPlaying: false, Visible: true, BackgroundTransparency: 0, LocalTransparencyModifier: 0, Size: new V3(2, 2, 2), MaxActivationDistance: 10 };
class Signal { constructor() { this.l = new Set(); } fire(...a) { for (const f of [...this.l]) f(...a); }
  *Connect(f) { const o = current; const h = (...a) => spawn(f, a, o); this.l.add(h); const s = this; return [new Val("Connection", { *Disconnect() { s.l.delete(h); return []; } })]; }
  *Once(f) { const o = current; const h = (...a) => { this.l.delete(h); spawn(f, a, o); }; this.l.add(h); return []; }
  *Wait() { return yield { signal: this }; } }
class Inst {
  constructor(cls, name) { if (!(cls in CLASSES)) throw new Error("ismeretlen osztály: " + cls); this.cls = cls; this.p = { ...DEFAULTS_FOR(cls) }; this.allowed = new Set(CLASSES[cls].split(" ")); this.name = name ?? cls; this.kids = []; this.parent = null; this.attrs = {}; this.ev = {}; this.dead = false; for (const e of EVENTS[cls] ?? []) this.ev[e] = new Signal(); }
  sig(n) { return this.ev[n] ??= new Signal(); }
  clone() { const map = new Map(), copy = (i) => { const c = new Inst(i.cls, i.name); map.set(i, c); Object.assign(c.p, i.p); Object.assign(c.attrs, i.attrs); c.char = i.char; c.scale = i.scale; for (const k of i.kids) copy(k).setParent(c); return c; }, top = copy(this); for (const c of map.values()) for (const [k, v] of Object.entries(c.p)) if (map.has(v)) c.p[k] = map.get(v); return top; }
  get isPart() { return this.cls === "Part" || this.cls === "SpawnLocation" || this.cls === "WedgePart"; }
  setParent(np) { if (this.dead && np) throw new Error("törölt példány szülőzése: " + this.name); if (this.parent) this.parent.kids.splice(this.parent.kids.indexOf(this), 1); this.parent = np ?? null; if (np) np.kids.push(this); if (!gridDirty) gridDirty = this.solid(); }
  solid() { return this.isPart && this.p.CanCollide || this.kids.some((k) => k.solid()); } // csak a tömör dolgok változtatják meg az útkeresést
  *desc() { for (const k of this.kids) { yield k; yield* k.desc(); } }
  find(n, deep) { return deep ? [...this.desc()].find((k) => k.name === n) : this.kids.find((k) => k.name === n); }
}
const DEFAULTS_FOR = (cls) => { const o = {}; for (const k of CLASSES[cls].split(" ")) if (k in DEFAULTS) o[k] = DEFAULTS[k]; if (cls.match(/Part|Spawn/)) { o.CFrame = new CF(); o.AssemblyLinearVelocity = new V3(); } return o; };
const arr = (a) => { const t = new Table(); a.forEach((v, i) => t.m.set(i + 1, v)); return t; };
const list = (t) => { const r = []; for (let i = 1; t.m.has(i); i++) r.push(t.m.get(i)); return r; };
const isA = (i, c) => i.cls === c || (c === "BasePart" && i.isPart);
function pivot(i, cf) { if (i.isPart) { i.p.CFrame = cf; return; } const r = i.find("HumanoidRootPart"), d = cf.mul(r.p.CFrame.inv()); for (const k of i.desc()) if (k.isPart && k !== r) k.p.CFrame = d.mul(k.p.CFrame); r.p.CFrame = cf; }

const METHODS = {
  *Clone() { return [this.clone()]; }, *GetPropertyChangedSignal(n) { if (!this.allowed.has(n)) throw new Error(`nincs ilyen tulajdonság: ${n}`); return [this.sig("." + n)]; },
  *FindFirstChild(n, d) { return [this.find(n, d)]; }, *WaitForChild(n, timeout) { const end = now + (timeout ?? 30); while (!this.find(n)) { if (now > end) { if (timeout) return []; throw new Error(`WaitForChild végtelen várakozás: ${n}`); } yield { wait: 0.05 }; } return [this.find(n)]; },
  *FindFirstChildOfClass(c) { return [this.kids.find((k) => k.cls === c)]; }, *GetChildren() { return [arr([...this.kids])]; }, *GetDescendants() { return [arr([...this.desc()])]; },
  *IsA(c) { return [isA(this, c)]; }, *Destroy() { if (this.dead) return []; for (const k of [...this.desc()]) { k.dead = true; } this.setParent(null); this.dead = true; return []; }, *ClearAllChildren() { for (const k of [...this.kids]) k.setParent(null); return []; },
  *SetAttribute(n, v) { if (this.attrs[n] !== v) { this.attrs[n] = v; this.sig("@" + n).fire(); } return []; }, *GetAttribute(n) { return [this.attrs[n]]; }, *GetAttributeChangedSignal(n) { return [this.sig("@" + n)]; },
  *PivotTo(cf) { pivot(this, cf); return []; }, *GetScale() { return [this.scale ?? 1]; }, *SetNetworkOwner() { return []; }, *ScaleTo(k) { if (typeof k !== "number") throw new Error("ScaleTo: szám kell"); const r = this.find("HumanoidRootPart"), i = r.p.CFrame.inv(); for (const x of this.desc()) if (x.isPart) { const l = i.mul(x.p.CFrame); x.p.CFrame = r.p.CFrame.mul(CF.of(l.Position.mul(k), l.m)); x.p.Size = x.p.Size.mul(k); } this.scale = k; return []; }, *Raycast(o, d, params) { return [raycast(o, d, list(params.FilterDescendantsInstances))]; },
  *Fire(...a) { this.ev.Event.fire(...a); return []; }, *Emit() { return []; }, *GetServerTimeNow() { return [now + 5000]; },
  *FireAllClients(...a) { this.ev.OnClientEvent.fire(...a); onServerMessage(a); return []; }, *FireClient(pl, ...a) { if (pl.cls !== "Player") throw new Error("FireClient: az első paraméter nem játékos"); onServerMessage(a, pl); if (pl === players[0]) this.ev.OnClientEvent.fire(...a); return []; }, *FireServer(...a) { this.ev.OnServerEvent.fire(players[0], ...a); return []; },
  *Play() { this.p.IsPlaying = true; return []; }, *Stop() { this.p.IsPlaying = false; return []; }, *LoadAnimation() { return [new Val("Track", { IsPlaying: false, *Play() { this.IsPlaying = true; return []; }, *Stop() { this.IsPlaying = false; return []; }, *AdjustSpeed(k) { if (!(k >= 0)) throw new Error("AdjustSpeed: szám kell"); return []; } })]; },
  *MoveTo(pos) { this.goal = pos; return []; }, *LoadCharacter() { loadCharacter(this); return []; },
};
const WRITABLE_VAL = new Set(["RaycastParams", "Track"]);

// --- futtatórendszer a lefordított kódhoz -----------------------------------
const typeOf = (v) => v == null ? "nil" : v instanceof Table ? "table" : typeof v === "function" ? "function" : typeof v === "object" ? "userdata" : typeof v;
const num = (a, b, l, op) => { if (typeof a !== "number" || typeof b !== "number") err(`${op}: ${typeOf(a)} és ${typeOf(b)}`, l); };
const R = {
  t: (v) => v !== undefined && v !== null && v !== false,
  eq: (a, b) => (a ?? undefined) === (b ?? undefined) || (a instanceof V3 && b instanceof V3 && a.X === b.X && a.Y === b.Y && a.Z === b.Z),
  table(items) { const t = new Table(); let n = 1; for (const [k, a, b] of items) if (k === 1) { if (b !== undefined) t.m.set(a, b); } else if (k === 2) a.forEach((v) => t.m.set(n++, v)); else { if (a !== undefined) t.m.set(n, a); n++; } return t; },
  global(n, l) { if (n === "script") return scriptOf(current); if (!(n in G)) err("ismeretlen globális: " + n, l); return G[n]; },
  index(o, k, l) {
    if (o == null) err(`nil indexelése: .${String(k)}`, l);
    if (o instanceof Table) { if (o.m.has(k)) return o.m.get(k); const ix = o.meta?.m.get("__index"); return ix ? R.index(ix, k, l) : undefined; }
    if (o instanceof Inst) {
      if (k === "Name") return o.name; if (k === "Parent") return o.parent ?? undefined; if (k === "Position" && o.isPart) return o.p.CFrame.Position;
      if (k in METHODS) return METHODS[k].bind(o); if (o.ev[k]) return o.ev[k]; if (o.allowed.has(k)) return o.p[k];
      const c = o.find(k); if (c) return c; err(`${o.cls} "${o.name}": nincs ilyen: ${k}`, l);
    }
    if (o instanceof EnumItem && k === "Name") return o.short;
    if (typeof o === "string") return undefined;
    if (o[k] === undefined && !(o instanceof Val && WRITABLE_VAL.has(o.kind))) err(`${o.constructor.name}/${o.kind ?? ""}: nincs ilyen: ${String(k)}`, l);
    return typeof o[k] === "function" ? o[k].bind(o) : o[k];
  },
  setindex(o, k, v, l) {
    if (o == null) err(`nil írása: .${String(k)}`, l);
    if (o instanceof Table) { if (k === undefined) err("nil kulcs", l); v === undefined ? o.m.delete(k) : o.m.set(k, v); return; }
    if (o instanceof Inst) {
      if (k === "Name") { o.name = v; return; } if (k === "Parent") { o.setParent(v); return; }
      if (!o.allowed.has(k)) err(`${o.cls} "${o.name}": nem írható: ${k}`, l);
      if (v === undefined && k !== "Character" && k !== "SelectedObject") err(`${o.cls}.${k} = nil`, l);
      if (["Color", "BackgroundColor3", "TextColor3", "Ambient"].includes(k) && v.kind !== (["ParticleEmitter", "UIGradient", "Trail"].includes(o.cls) ? "ColorSequence" : "Color3")) err(`${k}: nem Color3`, l);
      if (["Brightness", "Transparency", "WalkSpeed", "FogEnd", "Volume", "PlaybackSpeed"].includes(k) && typeof v !== "number" && v.kind !== "NumberSequence") err(`${k}: nem szám`, l);
      if (o.isPart && k === "Position") { o.p.CFrame = CF.of(v, o.p.CFrame.m); gridDirty = true; return; }
      if (k === "CanCollide" || o.p.CanCollide && (k === "CFrame" || k === "Size")) gridDirty = true;
      o.p[k] = v; return;
    }
    if (o instanceof Val) { o[k] = v; return; } err("nem írható: " + typeOf(o), l);
  },
  *call(f, a, l) { if (typeof f !== "function") err(`nem függvényt hív: ${typeOf(f)}`, l); try { return (yield* f(...a)) ?? []; } catch (e) { if (!e.at) { e.at = true; e.message = e.message.startsWith(current) ? e.message : `${current}:${l}: ${e.message}`; } throw e; } },
  *method(o, k, a, l) { if (typeof o === "string") return yield* R.call(G.string.m.get(k), [o, ...a], l); const f = R.index(o, k, l); if (f === undefined) err(`nincs ilyen metódus: ${k}`, l); return yield* R.call(f, o instanceof Table ? [o, ...a] : a, l); },
  len: (t, l) => typeof t === "string" ? new TextEncoder().encode(t).length : t instanceof Table ? list(t).length : err("# nem táblán: " + typeOf(t), l),
  unm: (a, l) => a instanceof V3 ? a.mul(-1) : (num(a, 0, l, "-"), -a),
  add: (a, b, l) => a instanceof V3 && b instanceof V3 ? a.add(b) : a instanceof CF && b instanceof V3 ? CF.of(a.Position.add(b), a.m) : (num(a, b, l, "+"), a + b),
  sub: (a, b, l) => a instanceof CF && b instanceof V3 ? CF.of(a.Position.add(b.mul(-1)), a.m) : a instanceof V3 && b instanceof V3 ? a.add(b.mul(-1)) : (num(a, b, l, "-"), a - b),
  mul: (a, b, l) => a instanceof CF && b instanceof V3 ? a.Position.add(a.rot(b)) : a instanceof V3 && b instanceof V3 ? new V3(a.X * b.X, a.Y * b.Y, a.Z * b.Z) : a instanceof V3 && typeof b === "number" ? a.mul(b) : b instanceof V3 && typeof a === "number" ? b.mul(a) : a instanceof CF && b instanceof CF ? a.mul(b) : (num(a, b, l, "*"), a * b),
  div: (a, b, l) => (num(a, b, l, "/"), a / b), idiv: (a, b, l) => (num(a, b, l, "//"), Math.floor(a / b)), mod: (a, b, l) => (num(a, b, l, "%"), a - Math.floor(a / b) * b), pow: (a, b, l) => (num(a, b, l, "^"), a ** b),
  concat: (a, b, l) => { for (const v of [a, b]) if (!["string", "number"].includes(typeof v)) err(".. nem szöveggel: " + typeOf(v), l); return `${a}${b}`; },
  lt: (a, b, l) => (num(a, b, l, "<"), a < b), gt: (a, b, l) => (num(a, b, l, ">"), a > b), le: (a, b, l) => (num(a, b, l, "<="), a <= b), ge: (a, b, l) => (num(a, b, l, ">="), a >= b),
  iter: ([t], l) => t instanceof Table ? [...t.m].sort((a, b) => typeof a[0] === "number" && typeof b[0] === "number" ? a[0] - b[0] : 0) : err("bejárás nem táblán: " + typeOf(t), l),
};
const T = (o) => { const t = new Table(); for (const k in o) t.m.set(k, o[k]); return t; };
const fn = (f) => function* (...a) { const r = f(...a); return r === undefined ? [] : [r]; };
const services = {}; const service = (n) => services[n] ??= new Inst(n === "Workspace" || n === "Lighting" ? n : "Service", n);
const workspace = service("Workspace");
const color = (r, g, b) => { if ([r, g, b].some((v) => !(v >= 0 && v <= 255))) throw new Error("rossz szín"); return new Val("Color3", { r, g, b, *Lerp(o, t) { return [color(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t)]; } }); };
const G = {
  game: { GetService: function* (n) { return [service(n)]; }, BindToClose: function* () { return []; } }, workspace,
  Instance: T({ new: fn((c) => new Inst(c)) }), Vector3: T({ new: fn((...a) => new V3(...a)) }), Vector2: T({ new: fn((x, y) => new Val("Vector2", { x, y, X: x, Y: y })) }),
  CFrame: T({ new: fn((...a) => a[0] instanceof V3 ? new CF(a[0]) : new CF(new V3(...a))), lookAt: fn((a, b) => new CF(a, b.add(a.mul(-1)).Unit)), Angles: fn((...a) => CF.angles(...a)) }),
  Color3: T({ fromHSV: fn((h, s, v) => { const f = (n) => { const k = (n + h * 6) % 6; return 255 * (v - v * s * Math.max(0, Math.min(k, 4 - k, 1))); }; return color(f(5), f(3), f(1)); }), fromRGB: fn(color), new: fn((r, g, b) => color(r * 255, g * 255, b * 255)) }), UDim2: T({ new: fn((...a) => { if (a.length !== 4) throw new Error("UDim2.new: 4 szám kell"); return new Val("UDim2", { a }); }) }), NumberRange: T({ new: fn((a, b = a) => new Val("NumberRange", { a, b })) }), NumberSequenceKeypoint: T({ new: fn((t, v) => new Val("NSK", { t, v })) }), ColorSequence: T({ new: fn((a, b = a) => new Val("ColorSequence", { a, b })) }), NumberSequence: T({ new: fn((a, b = a) => { const k = a instanceof Table ? list(a).map((x) => [x.t, x.v]) : [[0, a], [1, b]]; if (k[0][0] !== 0 || k.at(-1)[0] !== 1) throw new Error("NumberSequence: 0-tól 1-ig"); return new Val("NumberSequence", { k }); }) }), UDim: T({ new: fn((...a) => new Val("UDim", { a })) }),
  TweenInfo: T({ new: fn((s) => new Val("TweenInfo", { s })) }), RaycastParams: T({ new: fn(() => new Val("RaycastParams", {})) }),
  Enum: new Proxy({}, { get: (_, a) => new Proxy({}, { get: (_, b) => enumItem(`${String(a)}.${String(b)}`) }) }),
  math: T({ huge: Infinity, abs: fn(Math.abs), max: fn(Math.max), atan: fn(Math.atan), atan2: fn(Math.atan2), ceil: fn(Math.ceil), min: fn(Math.min), sin: fn(Math.sin), cos: fn(Math.cos), floor: fn(Math.floor), sqrt: fn(Math.sqrt), pi: Math.PI, rad: fn((d) => d * Math.PI / 180), clamp: fn((v, a, b) => Math.min(Math.max(v, a), b)), random: fn((a, b) => a === undefined ? random() : b === undefined ? 1 + Math.floor(random() * a) : a + Math.floor(random() * (b - a + 1))) }),
  tonumber: fn((v) => { const n = typeof v === "string" && v.trim() ? Number(v) : typeof v === "number" ? v : NaN; return Number.isNaN(n) ? undefined : n; }),
  string: T({ upper: fn((s) => s.toUpperCase()), find: fn((s, p, from, plain) => { if (!plain) throw new Error("string.find: csak sima keresés"); const i = s.indexOf(p, from - 1); return i < 0 ? undefined : i + 1; }), match: fn((s, p) => { if (p !== "%d+") throw new Error("string.match: csak %d+ van megírva"); return s.match(/\d+/)?.[0]; }), format: fn((f, ...a) => f.replace(/%[ds]/g, () => String(a.shift()))) }), utf8: T({ len: fn((s) => [...s].length) }), os: T({ clock: fn(() => now + 1000) }),
  table: T({ clear: fn((t) => { t.m.clear(); }), find: fn((t, v) => { const i = list(t).indexOf(v); return i < 0 ? undefined : i + 1; }), concat: fn((t, s = "") => list(t).join(s)), clone: fn((t) => { const c = new Table(); c.m = new Map(t.m); return c; }), insert: fn((t, a, b) => { const l = list(t); if (b === undefined) { t.m.set(l.length + 1, a); return; } if (!(a >= 1 && a <= l.length + 1)) throw new Error("table.insert: rossz hely"); l.splice(a - 1, 0, b); l.forEach((v, i) => t.m.set(i + 1, v)); }), remove: fn((t, i) => { const l = list(t); const [v] = l.splice((i ?? l.length) - 1, 1); t.m.delete(l.length + 1); l.forEach((x, n) => t.m.set(n + 1, x)); return v; }) }),
  next: fn((t) => [...t.m.keys()][0]),
  task: T({ wait: function* (s = 0) { yield { wait: Math.max(s, 1 / 60) }; return [s]; }, spawn: function* (f, ...a) { return [spawn(f, a, current)]; }, cancel: function* (t) { if (!t?.g) throw new Error("task.cancel: nem szál"); t.dead = true; return []; }, delay: function* (s, f, ...a) { const o = current; at(now + s, () => spawn(f, a, o)); return []; } }),
  pcall: function* (f, ...a) { try { return [true, ...(yield* R.call(f, a))]; } catch (e) { if (!e.message.includes("DataStore")) errors.push(e.message + " (pcall elkapta)"); return [false, e.message]; } },
  setmetatable: fn((t, m) => (t.meta = m, t)), tostring: fn(String), type: fn(typeOf), typeof: fn(typeOf), warn: fn((...a) => { warnings.push(a.join(" ")); }), print: fn((...a) => { console.log(...a); }),
  require: function* (s) { if (!s?.path) throw new Error("require: nem modul"); if (!s.loaded) { const o = current; current = s.path; s.loaded = yield* compile(readFileSync(ROOT + s.path, "utf8"), s.path)(R)(); current = o; } return s.loaded; },
};
const SLOWRIG = arg("slowrig", 0.05); // ennyi másodperc egy karakter betöltése
{ const [w, h] = (process.argv.includes("--screen") ? process.argv[process.argv.indexOf("--screen") + 1] : "1000x600").split("x").map(Number), camera = new Inst("Camera"); camera.p.CFrame = new CF(new V3(0, 10, 0), new V3(0, -0.3, -1).Unit); camera.p.ViewportSize = new Val("Vector2", { x: w, y: h, X: w, Y: h }); workspace.p.CurrentCamera = camera; const input = service("UserInputService"); input.p.TouchEnabled = process.argv.includes("--touch"); input.p.KeyboardEnabled = !input.p.TouchEnabled; }
for (const k of ["GuiService", "Lighting", "Players", "TweenService", "PathfindingService", "CollectionService", "Debris", "SoundService", "UserInputService"]) service(k);
Object.assign(METHODS, {
  *GetPlayers() { return [arr([...players])]; }, *AddTag(i, t) { (i.tags ??= new Set()).add(t); this.sig("+" + t).fire(i); return []; }, *GetInstanceAddedSignal(t) { return [this.sig("+" + t)]; }, *GetTagged(t) { return [arr([...workspace.desc()].filter((i) => i.tags?.has(t)))]; },
  *AddItem(i, s) { at(now + s, () => { if (!i.dead) i.setParent(null); }); return []; },
  *Create(i, info, goal) { for (const k of goal.m.keys()) if (!i.allowed.has(k)) throw new Error(`Tween: ${i.cls}.${k}`); return [new Val("Tween", { *Play() { at(now + info.s, () => { for (const [k, v] of goal.m) if (!i.dead) i.name === "HumanoidRootPart" && k === "CFrame" ? pivot(i.parent, v) : R.setindex(i, k, v); }); return []; } })]; },
  *IsStudio() { return [false]; }, *LogOnboardingFunnelStepEvent(pl, step, name) { sent.push(["step", pl.p.UserId, step, name]); return []; }, *LogCustomEvent(pl, name, v, f) { if (!Number.isInteger(v) || ![...f.m].every(([k, x]) => /^CustomField0[123]$/.test(k) && typeof x === "string")) throw new Error("rossz esemény"); sent.push(["event", pl.p.UserId, name, v, ...f.m.values()]); return []; }, *LogEconomyEvent(pl, flow, cur, n, left, type, sku) { if (!(n > 0) || !(left >= 0) || typeof type !== "string") throw new Error("rossz pénzesemény"); sent.push(["coins", pl.p.UserId, flow.Name.split(".")[1], n, left, sku]); return []; },
  *GetDataStore() { if (NOSAVE) throw new Error("DataStore: you must publish this place"); return [new Inst("DataStore")]; },
  *GetAsync(k) { yield { wait: 0.3 }; flaky(); return [fromJson(store[k])]; },
  *UpdateAsync(k, f) { yield { wait: 0.3 }; flaky(); const [v] = yield* R.call(f, [fromJson(store[k])]); store[k] = toJson(v); return [v]; },
  *CreateHumanoidModelFromDescriptionAsync(d) { yield { wait: SLOWRIG }; return [rig("Lumi", d)]; }, *CreateHumanoidModelFromDescription(d) { return [rig("Lumi", d)]; }, *GetJoinData() { return [T(this.launch === undefined ? {} : { LaunchData: this.launch })]; }, *GetGuiInset() { return [new Val("Vector2", { X: 0, Y: 58 }), new Val("Vector2", { X: 0, Y: 0 })]; },
  *CreatePath() { return [new Val("Path", { Status: null, *ComputeAsync(a, b) { this.w = route(a, b); this.Status = enumItem(this.w ? "PathStatus.Success" : "PathStatus.NoPath"); if (!this.w) warnings.push(`nincs útvonal: ${fmt(a)} -> ${fmt(b)}`); yield { wait: 0.02 }; return []; }, *GetWaypoints() { return [arr(this.w.map((p) => new Val("Waypoint", { Position: p })))]; } })]; },
});

// --- ütemező -----------------------------------------------------------------
const sent = []; let queue = [], order = 0; const at = (t, f) => queue.push({ t, n: order++, f });
function spawn(f, a, owner) { const th = { g: f(...a), dead: false }; step(th, undefined, owner); return th; }
function step(th, v, owner) {
  if (th.dead) return; const g = th.g;
  const old = current; current = owner; let r;
  try { r = g.next(v); } catch (e) { errors.push(e.message); current = old; return; }
  current = old; if (r.done) return;
  if (r.value.signal) { const s = r.value.signal; const h = (...a) => { s.l.delete(h); step(th, a, owner); }; s.l.add(h); } else at(now + r.value.wait, () => step(th, undefined, owner));
}

// --- világ: falak, útkeresés, látás --------------------------------------------
const fmt = (v) => `(${v.X.toFixed(0)}, ${v.Z.toFixed(0)})`;
let gridDirty = true, grid = null; const BIG = GAME === "hamster"; const W = BIG ? 232 : GAME ? 164 : 100, X0 = BIG ? -116 : GAME ? -82 : -50, Z0 = BIG ? -116 : GAME ? -82 : -45;
// Elforgatott doboznál a befoglaló doboz fele mérete számít.
const half = (s) => { const m = s.p.CFrame.m, z = s.p.Size; if (m === ID) return z.mul(0.5); const a = (i) => (Math.abs(m[i]) * z.X + Math.abs(m[i + 1]) * z.Y + Math.abs(m[i + 2]) * z.Z) / 2; return new V3(a(0), a(3), a(6)); };
const solids = () => [...workspace.desc()].filter((i) => i.isPart && i.p.CanCollide && !i.char);
function makeGrid() {
  grid = new Uint8Array(W * W); gridDirty = false;
  for (const s of solids()) { const c = s.p.CFrame.Position, z = half(s).mul(2); if (c.Y + z.Y / 2 < 0.5 || c.Y - z.Y / 2 > 5) continue; const r = 1.4;
    for (let x = Math.ceil(c.X - z.X / 2 - r - X0); x <= c.X + z.X / 2 + r - X0; x++) for (let y = Math.ceil(c.Z - z.Z / 2 - r - Z0); y <= c.Z + z.Z / 2 + r - Z0; y++) if (x >= 0 && y >= 0 && x < W && y < W) grid[y * W + x] = 1; }
}
const cell = (v) => { let x = Math.round(v.X - X0), y = Math.round(v.Z - Z0); if (!grid[y * W + x]) return y * W + x; for (let r = 1; r < 9; r++) for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) { const i = (y + dy) * W + x + dx; if (!grid[i] && !raycast(v, new V3(dx, 0, dy), [], 2)) return i; } return -1; };
function flood(from) { if (gridDirty) makeGrid(); const s = cell(from), prev = new Int32Array(W * W).fill(-1), q = [s]; if (s < 0) return prev; prev[s] = s; for (let h = 0; h < q.length; h++) { const c = q[h]; for (const d of [1, -1, W, -W]) { const n = c + d; if (n >= 0 && n < W * W && !grid[n] && prev[n] < 0) { prev[n] = c; q.push(n); } } } return prev; }
const world = (i) => new V3((i % W) + X0, 3, Math.floor(i / W) + Z0);
function route(a, b) { const prev = flood(a); let e = -1, best = 7.5; for (let i = 0; i < W * W; i++) if (prev[i] >= 0) { const d = flat(world(i), b); if (d < best) { best = d; e = i; } } if (e < 0) return null; const r = [b]; for (let c = e; prev[c] !== c; c = prev[c]) r.push(world(c)); r.push(a); return r.reverse(); }
function raycast(o, d, ignore, fixedY) { for (const s of [...workspace.desc()]) { if (!s.isPart || !s.p.CanQuery || s.char || (fixedY && !s.p.CanCollide) || ignore.some((i) => s === i)) continue; if (ignore.length && ignore.some((i) => { for (let p = s; p; p = p.parent) if (p === i) return true; })) continue; const c = s.p.CFrame.Position, h = half(s); let a = 0, b = 1, hit = true; for (const k of ["X", "Y", "Z"]) { const lo = c[k] - h[k] - o[k], hi = c[k] + h[k] - o[k]; if (Math.abs(d[k]) < 1e-9) { if (lo > 0 || hi < 0) { hit = false; break; } } else { const t1 = lo / d[k], t2 = hi / d[k]; a = Math.max(a, Math.min(t1, t2)); b = Math.min(b, Math.max(t1, t2)); } } if (hit && a <= b && a > 0) return s; } return undefined; }

// Az R15-ös test részei: [név, méret, közép a HumanoidRootPart-hoz képest]
const BODY = [["Head", 1.2, 1.2, 1.2, 0, 1.6, 0], ["UpperTorso", 2, 1.6, 1, 0, 0.2, 0], ["LowerTorso", 2, 0.4, 1, 0, -0.8, 0]];
for (const [n, k] of [["Left", -1], ["Right", 1]]) BODY.push([n + "UpperArm", 1, 1.17, 1, k * 1.5, 0.42, 0], [n + "LowerArm", 1, 1.05, 1, k * 1.5, -0.4, 0], [n + "Hand", 1, 0.3, 1, k * 1.5, -1.05, 0], [n + "UpperLeg", 1, 1.22, 1, k * 0.5, -1.4, 0], [n + "LowerLeg", 1, 1.19, 1, k * 0.5, -2.2, 0], [n + "Foot", 1, 0.3, 1, k * 0.5, -2.85, 0]);
function rig(name, d) { const m = new Inst("Model", name), w = d?.p.WidthScale ?? 1, t = d?.p.DepthScale ?? 1; const add = (n, size, at) => { const p = new Inst("Part", n); p.char = true; p.p.Size = size; p.p.CFrame = new CF(at); p.p.Color = d?.p[n === "Head" ? "HeadColor" : n.includes("Torso") ? "TorsoColor" : n.replace(/(Upper|Lower)/, "").replace("Hand", "Arm").replace("Foot", "Leg") + "Color"] ?? color(200, 200, 200); p.setParent(m); };
  add("HumanoidRootPart", new V3(2, 2, 1), new V3()); m.kids[0].p.Transparency = 1; for (const [n, x, y, z, a, b, c] of BODY) add(n, n === "Head" ? new V3(x, y, z) : new V3(x * w, y, z * t), new V3(a * w, b, c)); const h = new Inst("Humanoid", "Humanoid"); h.p.HipHeight = 2; h.setParent(m); return m; }
function loadCharacter(pl) { if (pl.p.Character) pl.p.Character.setParent(null); const c = rig(pl.name); c.setParent(workspace); const s = workspace.find("Spawn", true); pivot(c, new CF(s ? s.p.CFrame.Position.add(new V3(0, 3, 0)) : new V3(0, 3, 0))); pl.p.Character = c; pl.path = null; pl.ev.CharacterAdded.fire(c); pl.ev.CharacterAppearanceLoaded.fire(c); }

// --- szkriptek betöltése a pályafájllal egyező helyre -----------------------------
const byPath = {}; const scriptOf = (p) => byPath[p];
for (const [dir, parentName, folder] of [["shared", "ReplicatedStorage", "Shared"], ["server", "ServerScriptService", "Server"], ["client", "StarterPlayer", "Client"]]) {
  const f = new Inst("Folder", folder); f.setParent(service(parentName));
  for (const file of readdirSync(ROOT + dir)) { if (!file.endsWith(".luau")) continue; const s = new Inst("Script", file.replace(/(\.(server|client))?\.luau$/, "")); s.path = `${dir}/${file}`; byPath[s.path] = s; s.setParent(f); }
}
const run = (p) => spawn(compile(readFileSync(ROOT + p, "utf8"), p)(R), [], p);

// --- mentés: JSON-on át, mint a valódi DataStore; --flaky esetén minden második hívás elhasal
const NOSAVE = process.argv.includes("--nosave"), FLAKY = process.argv.includes("--flaky"), RETURN = process.argv.includes("--return"), REJOIN = process.argv.includes("--rejoin"), SAVED = arg("saved", 0);
const store = SAVED ? { player_1: { unlocked: SAVED, endings: {} } } : {}; let calls = 0;
const flaky = () => { if (FLAKY && ++calls && random() < 0.6) throw new Error("DataStore: szándékos hiba"); };
const toJson = (v) => v instanceof Table ? Object.fromEntries([...v.m].map(([k, x]) => { if (typeof k !== "string") throw new Error("mentés: nem szöveg kulcs"); return [k, toJson(x)]; })) : v;
const fromJson = (v) => v && typeof v === "object" ? T(Object.fromEntries(Object.entries(v).map(([k, x]) => [k, fromJson(x)]))) : v;
const toServer = (pl, ...a) => service("ReplicatedStorage").find("StoryEvent").ev.OnServerEvent.fire(pl, ...a);
let menus = 0, titles = 0, menuTimer = false; const menuUnlocked = [];
function onMenu(p) {
  const n = p.m.get("unlocked"); if (!menuTimer) { menuTimer = true; menus++; at(now + 2, () => { menuUnlocked.push(lastUnlocked); log(`MENÜ: ${lastUnlocked} fejezet nyitott`);
    toServer(players[0], "PickChapter", lastUnlocked + 1); toServer(players[0], "PickChapter", "x"); toServer(players[0], "PickChapter"); // ezeket el kell utasítania
    for (const pl of players) toServer(pl, "PickChapter", lastUnlocked); }); } lastUnlocked = n;
}
let lastUnlocked = 1;

// --- botok ---------------------------------------------------------------------
const players = []; let endings = 0, lastObjective = "", objectiveSince = 0; const log = (m) => VERBOSE && console.log(`${now.toFixed(1).padStart(7)}  ${m}`);
function onServerMessage([kind, p], pl) {
  if (hooks) { hooks.message(kind, p, pl); return; }
  if (kind === "Dialogue") log(`${p.m.get("speaker") || "-"}: ${p.m.get("text")}`);
  else if (kind === "Objective") { log(`CÉL: ${p}`); lastObjective = p; objectiveSince = now; if (p) dump(p); }
  else if (kind === "Effect" && p === "Caught") { stats.caught++; log("*** elkapta"); } else if (kind === "Sound" && p === "Spotted") { stats.spotted++; log("*** meglátta"); }
  else if (kind === "Ending") { endings++; log("=== " + p.m.get("Subtitle")); } else if (kind === "Title") {
    log(`=== ${p.m.get("Title")}: ${p.m.get("Subtitle")}`); titles++; objectiveSince = now; dump("cím: " + p.m.get("Subtitle"));
    if (RETURN && titles === 2) at(now + 60, () => { log("*** vissza a menübe"); toServer(players[0], "ReturnToMenu"); at(now + 3, () => players.slice(1).forEach((pl) => toServer(pl, "ReturnToMenu"))); });
    if (REJOIN && titles === 2) at(now + 20, () => { const pl = players.pop(); log("*** kilép és visszajön: " + pl.name); services.Players.ev.PlayerRemoving.fire(pl); pl.p.Character.setParent(null); pl.setParent(null); at(now + 15, () => addPlayer(Number(pl.name.slice(3)))); });
  } else if (kind === "Menu") { dump("menü"); onMenu(p); } else if (kind === "MenuClosed") menuTimer = false;
}
// --dump mappa: minden új célnál és címnél lefényképezi a jelenetet a nézegetőnek (view.mjs)
const DUMP = process.argv.includes("--dump") ? process.argv[process.argv.indexOf("--dump") + 1] : ""; let dumps = 0;
const plain = (v) => v instanceof Inst || v instanceof Table ? undefined : v instanceof V3 ? [v.X, v.Y, v.Z] : v instanceof CF ? [v.Position.X, v.Position.Y, v.Position.Z, ...v.m] : v instanceof EnumItem ? v.Name.split(".")[1] : v instanceof Val ? v.kind === "Color3" ? [v.r, v.g, v.b] : typeof v === "function" ? undefined : Object.fromEntries(Object.entries(v).map(([k, x]) => [k, plain(x)])) : v;
const tree = (i) => ({ c: i.cls, n: i.name, ...Object.fromEntries(Object.entries(i.p).filter(([k]) => k !== "Character" && k !== "PrimaryPart" && !k.startsWith("Part")).map(([k, v]) => [k, plain(v)])), kids: i.kids.map(tree) });
function dump(label) { if (!DUMP) return; at(now + 1.5, () => writeFileSync(`${DUMP}/${String(dumps++).padStart(2, "0")}.json`, JSON.stringify({ label, map: tree(workspace.find("Map")), lighting: tree(service("Lighting")), gui: players[0]?.find("PlayerGui") && tree(players[0].find("PlayerGui")) }))); }
const rootOf = (c) => c?.find("HumanoidRootPart"); const pos = (i) => i.p.CFrame.Position; const flat = (a, b) => Math.hypot(a.X - b.X, a.Z - b.Z);
function walk(root, target, speed, dt) { const d = target.add(pos(root).mul(-1)); const f = new V3(d.X, 0, d.Z), m = f.Magnitude; if (m < 0.05) { root.p.AssemblyLinearVelocity = new V3(); return true; } const s = Math.min(m, speed * dt); root.p.AssemblyLinearVelocity = f.mul(speed / m); pivot(root.parent, new CF(new V3(pos(root).X + f.X * s / m, 3, pos(root).Z + f.Z * s / m), f.Unit)); return s === m; }
function bot(pl, dt) {
  const root = rootOf(pl.p.Character); if (!root) return; const map = workspace.find("Map"); const lumi = rootOf(map?.find(workspace.attrs.Hunter ?? "Lumi"));
  if (pl.attrs.HiddenIn) { pl.hideTime = (pl.hideTime ?? 0) + dt; if (pl.hideTime > 9 && (!lumi || flat(pos(lumi), pos(root)) > 14 || pl.hideTime > 25)) { pl.hideTime = 0; service("ReplicatedStorage").find("StoryEvent").ev.OnServerEvent.fire(pl, "LeaveHide"); } return; }
  if (root.p.Anchored) { warnings.push("lehorgonyozva maradt"); return; }
  if (now < (pl.busy ?? 0)) return; const near = lumi ? flat(pos(lumi), pos(root)) : 99, hunt = workspace.attrs.Hunting;
  const prompts = [...workspace.desc()].filter((i) => i.cls === "ProximityPrompt" && i.p.Enabled);
  // Üldözésnél, ha közel van, elbújik; különben a feladattal halad.
  let goal = prompts.filter((q) => !["Hide"].includes(q.p.ActionText) && !(q.p.ObjectText === "Small music box") && !(q.parent.name === "Note" && hunt) && !(q.parent.name === "Note" && lastObjective !== "Read the note") && !(q.parent.name === "StorageDoor" && lastObjective !== "Unlock the storage room") && !(q.parent.name === "FrontDoor" && !/^(Escape|Choose)/.test(lastObjective)) && !(q.parent.name === "FrontDoorKey" && !lastObjective.startsWith("Find the front")));
  if (lastObjective.startsWith("Choose") && CHOICE) goal = goal.filter((q) => q.parent.name === [, "KitchenTable", "FrontDoor", "HumanoidRootPart"][CHOICE]);
  if (hunt && near < 22 && near > 12) { const h = prompts.filter((q) => q.p.ActionText === "Hide" && flat(pos(q.parent), pos(root)) < 24); if (h.length) goal = h; }
  if (hunt && near < 10) { const c = prompts.filter((q) => q.p.ObjectText === "Small music box" && flat(pos(q.parent), pos(root)) < 9); if (c.length) goal = c; }
  goal = goal.sort((a, b) => flat(pos(a.parent), pos(root)) - flat(pos(b.parent), pos(root)))[0]; if (!goal) { root.p.AssemblyLinearVelocity = new V3(); return; }
  if (goal !== pl.goal || !pl.path?.length || now > pl.replan) { pl.goal = goal; pl.replan = now + 1; pl.path = route(pos(root), pos(goal.parent)); if (!pl.path) { if (!pl.warned?.has(goal)) { (pl.warned ??= new Set()).add(goal); errors.push(`A bot nem ér oda: ${goal.parent.name} ${fmt(pos(goal.parent))} innen ${fmt(pos(root))}, cél: ${lastObjective}`); } return; } }
  const d = pos(goal.parent).add(pos(root).mul(-1)).Magnitude;
  if (d <= Math.min(goal.p.MaxActivationDistance, 7)) { pl.busy = now + 0.3 + random() * 5; if (goal.p.ActionText === "Hide") { stats.hid++; dump("búvóhely"); } goal.ev.Triggered.fire(pl); pl.path = null; return; }
  while (pl.path.length > 1 && flat(pl.path[0], pos(root)) < 0.8) pl.path.shift(); walk(root, pl.path[0], pl.p.Character.find("Humanoid").p.WalkSpeed, dt);
}
function addPlayer(i, launch) { const pl = new Inst("Player", "Bot" + i); pl.launch = launch; pl.p.DisplayName = "Bot" + i; pl.p.UserId = i; new Inst("PlayerGui", "PlayerGui").setParent(pl); pl.setParent(services.Players); players.push(pl); services.Players.ev.PlayerAdded.fire(pl); loadCharacter(pl); }

if (GAME) {
  hooks = (await import(`./${GAME}.mjs`)).default({ players, sent, workspace, services, store, errors, warnings, V3, CF, pos, rootOf, flat, pivot, route, walk, random, arg, log, list, addPlayer, loadCharacter, at: (s, f) => at(now + s, f), writeFileSync, plain, tree, service, DUMP, NOSAVE, time: () => now });
  run("server/Main.server.luau"); at(0.5, () => { for (let i = 1; i <= PLAYERS; i++) addPlayer(i); services.Players.p.LocalPlayer = players[0]; for (const f of readdirSync(ROOT + "client")) run("client/" + f); });
  const DT = 0.05;
  for (let t = 0; !hooks.done() && now < 4000 && errors.length < 10; t++) { now = t * DT;
    for (;;) { let b = null; for (const q of queue) if (q.t <= now && (!b || q.t < b.t || (q.t === b.t && q.n < b.n))) b = q; if (!b) break; queue.splice(queue.indexOf(b), 1); b.f(); }
    hooks.tick(DT); }
  hooks.finish(); for (const w of new Set(warnings)) console.log("  figyelmeztetés: " + w); for (const e of new Set(errors)) console.log("  HIBA: " + e);
  if (process.argv.includes("--enums")) console.log([...enums].sort().join("\n"));
  process.exit(errors.length || !hooks.done() ? 1 : 0);
}
if (START > 1) workspace.attrs.StartChapter = START;
run("server/Main.server.luau");
at(0.5, () => { for (let i = 1; i <= PLAYERS; i++) addPlayer(i); services.Players.p.LocalPlayer = players[0]; for (const f of readdirSync(ROOT + "client")) run("client/" + f); });
const DT = 0.05; let nextTick = 0;
// Rángatózás mérése: üldözés közben hányszor fordul vissza hirtelen (0,3 mp-en belül 100 foknál többet).
function jitter(npc, dt) { if (!workspace.attrs.Hunting || npc.name !== (workspace.attrs.Hunter ?? "Lumi")) return; stats.huntTime += dt; const v = rootOf(npc).p.AssemblyLinearVelocity; if (v.Magnitude < 1) return;
  const u = v.Unit; npc.trail = (npc.trail ?? []).filter((x) => now - x.t < 0.3); if (npc.trail.some((x) => x.u.X * u.X + x.u.Z * u.Z < -0.17)) { stats.turns++; npc.trail = []; } npc.trail.push({ t: now, u }); }
let endedAt = 0; const SETTLE = FLAKY ? 400 : 8; // a mentés a fejezet vége után még fut
while ((endings < GOAL || now < (endedAt ||= now) + SETTLE) && now < 4000 && errors.length < 10) {
  now = nextTick; nextTick += DT;
  for (;;) { let b = null; for (const q of queue) if (q.t <= now && (!b || q.t < b.t || (q.t === b.t && q.n < b.n))) b = q; if (!b) break; queue.splice(queue.indexOf(b), 1); b.f(); }
  for (const pl of players) bot(pl, DT);
  for (const npc of workspace.find("Map")?.kids.filter((k) => k.cls === "Model") ?? []) { const h = npc.find("Humanoid"); if (h.goal) walk(rootOf(npc), h.goal, h.p.WalkSpeed, DT); jitter(npc, DT); }
  if (endings < GOAL && lastObjective && now - objectiveSince > 400) { errors.push(`Elakadt ennél a célnál: "${lastObjective}"`); break; }
}
if (!NOSAVE && START === 1) for (const pl of players) { const s = store["player_" + pl.p.UserId]; if (!s || s.unlocked < Math.min(GOAL, 3) + (SAVED ? 0 : 1)) errors.push(`Hibás mentés: ${pl.name}: ${JSON.stringify(s)}`); }
if (RETURN && (menus < 2 || menuUnlocked[1] < 2)) errors.push(`Visszalépés után a menü hibás: ${menuUnlocked}`);
if (SAVED && menuUnlocked[0] !== Math.min(SAVED, 3)) errors.push(`Nem töltötte be a mentést: ${menuUnlocked}`);
if (VERBOSE) console.log("mentés: " + JSON.stringify(store));
console.log(`${process.argv.slice(2).filter((a) => a.startsWith("--") && a !== "--verbose").join(" ")}
  seed ${arg("seed", 1)}, ${PLAYERS} játékos: ${Math.min(endings, GOAL)}/${GOAL} fejezet kész ${(endedAt / 60).toFixed(1)} perc alatt; meglátta ${stats.spotted}x, elkapta ${stats.caught}x, elbújt ${stats.hid}x, visszafordult ${(stats.turns / Math.max(stats.huntTime / 60, 0.1)).toFixed(1)}x/perc`);
for (const w of new Set(warnings)) console.log("  figyelmeztetés: " + w);
for (const e of new Set(errors)) console.log("  HIBA: " + e);
if (process.argv.includes("--enums")) console.log([...enums].sort().join("\n"));
process.exit(errors.length || endings < GOAL ? 1 : 0);
