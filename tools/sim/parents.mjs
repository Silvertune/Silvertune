// Botok és ellenőrzések a Ground Your Parents! játékhoz:
//   node tools/sim/run.mjs --game parents [--days N] [--players N] [--clumsy 0-100] [--seed N] [--verbose]
//   --chaos      menet közben érkeznek, kilépnek, visszajönnek és meghalnak
//   --visit      a botok néha a szomszédnak segítenek
//   --rich       sok pénzzel indulnak, így minden fejlesztés sorra kerül
//   --openshop egyszer kinyitja a boltot (képhez)
//   --lazy       az 1. bot csak áll (így látszik, hogy magára hagyva sem áll meg a játék)
export default function parents(S) {
  const { players, workspace, store, errors, V3, pos, rootOf, flat, route, walk, random, arg, log, time } = S;
  const flag = (n) => process.argv.includes("--" + n), DAYS = arg("days", 3), CLUMSY = arg("clumsy", 20) / 100, CHAOS = flag("chaos"), RICH = flag("rich"), LAZY = flag("lazy"), VISIT = flag("visit");
  const n = { good: 0, bad: 0, ground: 0, catch: 0, help: 0, lamp: 0, bought: 0, left: 0, died: 0, reports: 0, grades: {}, quest: 0, rush: 0, gift: 0, deeds: {}, firstGround: [], firstFun: [] }, late = {}, gifts = new Set();
  const attr = (k) => workspace.attrs[k], map = () => workspace.find("Map"), actors = () => map()?.find("Actors")?.kids ?? [], event = () => S.service("ReplicatedStorage").find("HomeEvent");
  const tell = (pl, ...a) => event().ev.OnServerEvent.fire(pl, ...a), alive = (pl) => pl.p.Character?.find("Humanoid").p.Health > 0;
  const FIX = { couch: "down", cookies: "veg", draw: "clean", tv: "tv", phone: "bed", mud: "bath", music: "quiet", balloon: "throw", fridge: "close", karaoke: "quiet", paper: "clean", skate: "helmet", scooter: "slow", teeth: "teeth", grill: "outside", raccoon: "pet", candy: "nocandy", cheeks: "space" };
  const DEED = { "🛋️": "couch", "🍪": "cookies", "🖍️": "draw", "📺": "tv", "📱": "phone", "👣": "mud", "🎵": "music", "🎈": "balloon", "🧀": "fridge", "🎤": "karaoke", "🧻": "paper", "🛹": "skate", "🛵": "scooter", "🦷": "teeth", "🍖": "grill", "🦝": "raccoon", "🍬": "candy", "😚": "cheeks" }, OWNERS = { scooter: "Grandpa", teeth: "Grandpa", grill: "Uncle Bob", raccoon: "Uncle Bob", candy: "Grandma", cheeks: "Grandma" };
  if (RICH) for (let i = 1; i <= 6; i++) store["player_" + i] = { coins: 30000, stars: 50, days: 4, levels: {}, gift: { day: Math.floor(1.8e9 / 86400) - (i % 2 ? 1 : 3), streak: 2 } }; // a páratlanok sorozata folytatódik, a párosaké megszakadt
  let days = 0, phase = "", shots = 0, closing = 0, nextChaos = 8, nextId = 100, nextShop = 5, nextLook = 0; const final = [], gone = [], perDay = [];
  const go = (pl, goal, dt) => { const root = rootOf(pl.p.Character); if (!pl.path?.length || flat(pl.goal, goal) > 2 || time() > pl.replan) { pl.goal = goal; pl.replan = time() + 1.5; pl.path = route(pos(root), goal); if (!pl.path) { errors.push(`A bot nem ér oda: (${goal.X.toFixed(0)}, ${goal.Z.toFixed(0)}) innen (${pos(root).X.toFixed(0)}, ${pos(root).Z.toFixed(0)})`); return; } } while (pl.path.length > 1 && flat(pl.path[0], pos(root)) < 0.8) pl.path.shift(); walk(root, pl.path[0], pl.p.Character.find("Humanoid").p.WalkSpeed, dt); };
  const text = (m) => m.find("Head").find("Bubble").find("Text").p.Text;
  const mine = (pl) => actors().filter((m) => m.attrs.House === pl.attrs.Home);
  const photo = (label) => { if (S.DUMP && players[0]) S.writeFileSync(`${S.DUMP}/${String(shots++).padStart(2, "0")}-${label}.json`, JSON.stringify({ label, map: S.tree(map()), people: players.map((p) => S.tree(p.p.Character)), lighting: S.tree(S.service("Lighting")), gui: S.tree(players[0].find("PlayerGui")) })); };
  const leave = (pl) => { log(`--- ${pl.name} kilép`); n.left++; gone.push(pl.p.UserId); players.splice(players.indexOf(pl), 1); S.services.Players.ev.PlayerRemoving.fire(pl); const c = pl.p.Character; if (c) { for (const k of c.desc()) k.dead = true; c.dead = true; c.setParent(null); } pl.p.Character = undefined; pl.setParent(null); };
  const join = (id) => { log(`+++ ${id} érkezik (${attr("Phase")})`); S.addPlayer(id); players.at(-1).since = time(); };
  const die = (pl) => { const h = pl.p.Character?.find("Humanoid"); if (!h || h.p.Health <= 0) return; n.died++; h.p.Health = 0; S.at(5, () => { if (players.includes(pl)) S.loadCharacter(pl); }); };
  const chaos = () => { if (!CHAOS || time() < nextChaos) return; nextChaos = time() + 2 + random() * 10; const other = players.slice(1), one = other[Math.floor(random() * other.length)], dice = random();
    if (!one || dice < 0.5 && players.length < 8) { const back = gone.findIndex((id) => !players.some((p) => p.p.UserId === id)); if (back >= 0 && random() < 0.5) join(gone.splice(back, 1)[0]); else join(nextId++); } else if (dice < 0.85) leave(one); else die(one); };
  // Vásárlás, hibás kérésekkel; a pénz sosem lehet mínusz, a szint sosem csökkenhet
  const IDS = ["chores", "grandpa", "house", "shoes", "voice", "bob", "grandma"];
  const shop = () => { if (time() < nextShop || !players.length) return; nextShop = time() + 1; const pl = players[Math.floor(random() * players.length)], id = [...IDS, "x", 7, undefined][Math.floor(random() * 10)], before = pl.attrs["Up_" + id], coins = pl.attrs.Coins; tell(pl, "Buy", id); if (typeof id === "string" && pl.attrs["Up_" + id] > before) { n.bought++; if (!(pl.attrs.Coins < coins)) errors.push("Ingyen vett: " + id); }
    for (const p of players) { if (p.attrs.Coins < 0) errors.push("Mínusz pénz"); for (const i of IDS) { const l = p.attrs["Up_" + i]; if (l < (p["up" + i] ?? 0)) errors.push("Elveszett szint: " + i); p["up" + i] = l; } } };
  const press = (pl, m, option) => { if (!m.attrs.Options) return; if (pl !== players[0]) { tell(pl, "Choose", m.name, option); return; }
    // Az első bot a valódi gombokat nyomja: a képernyőn a jó gombnak kell lennie.
    const g = pl.find("PlayerGui").find("HomeGui"), opts = m.attrs.Options.split(","); if (opts.length === 1) { const b = g.find("Big"); if (!b.p.Visible) return; b.ev.Activated.fire(); } else { if (!g.find("Choices").p.Visible) return; g.find("Choices").find("Choice" + (opts.indexOf(option) + 1)).ev.Activated.fire(); } };
  const bot = (pl, dt) => { const root = rootOf(pl.p.Character); if (LAZY && pl === players[0]) return; if (root.p.Anchored) { errors.push("Lehorgonyzott játékos"); return; }
    if (time() < (pl.wait ?? 0)) return; const own = mine(pl); let list = own.filter((m) => m.attrs.Options); if ((VISIT || !own.length) && !list.length) list = actors().filter((m) => m.attrs.Options && m.attrs.Options !== "ground");
    if (attr("Phase") === "Report" || !list.length) return; const m = list.find((x) => x === pl.target) ?? list.sort((a, b) => flat(pos(rootOf(a)), pos(root)) - flat(pos(rootOf(b)), pos(root)))[0];
    if (m !== pl.target) { pl.target = m; pl.wait = time() + 0.3 + random() * 1.2; return; }
    if (flat(pos(rootOf(m)), pos(root)) > pl.attrs.Reach - 3) { go(pl, new V3(pos(rootOf(m)).X, 3, pos(rootOf(m)).Z), dt); return; }
    const opts = m.attrs.Options.split(","); let pick = opts[0]; if (opts.length === 3) { if (text(m).startsWith("🙄")) return; const deed = Object.entries(DEED).find(([k]) => text(m).startsWith(k)); if (!deed) { errors.push("Ismeretlen rosszaság: " + text(m)); return; } pick = FIX[deed[1]]; once("deed-" + deed[1], () => photo("deed-" + deed[1] + "-" + m.name.replace(" ", "_"))); n.deeds[deed[1]] = (n.deeds[deed[1]] ?? 0) + 1; if (OWNERS[deed[1]] && !m.name.startsWith(OWNERS[deed[1]])) errors.push(`Nem az ő csínye: ${m.name} ${deed[1]}`); if (!opts.includes(pick)) errors.push(`Nincs jó válasz: ${text(m)} / ${opts}`); if (new Set(opts).size !== 3) errors.push("Ismétlődő gomb: " + opts); if (random() < CLUMSY) pick = opts.find((o) => o !== pick); }
    if (random() < 0.05) tell(pl, "Choose", m.name, ["ground", "back", "x", 5][Math.floor(random() * 4)]); pl.wait = time() + 0.7 + random() * 1.5; press(pl, m, pick); };
  const check = () => { // folyamatos ellenőrzés: minden háznak a megfelelő családja van, senki sincs a pálya alatt, a ragadás kiderül
    const used = {}; for (const p of players) { const h = p.attrs.Home; if (h) { if (used[h]) errors.push("Két gazda egy házban"); used[h] = p; } }
    for (const m of actors()) { if (!used[m.attrs.House]) errors.push("Gazdátlan szülő: " + m.name); const y = pos(rootOf(m)).Y; if (!(y > 0.5 && y < 15)) errors.push(`${m.name} rossz magasságban: ${y.toFixed(1)} (${m.attrs.Act})`); }
    for (const p of players) if (p.attrs.Home && time() - (p.since ?? 0) > 3) { const want = 2 + (p.attrs.Up_grandpa ?? 0) + (p.attrs.Up_bob ?? 0) + (p.attrs.Up_grandma ?? 0), have = mine(p).length; if (have !== want) { if ((p.miss = (p.miss ?? 0) + 1) > 3) errors.push(`${p.name}: ${have} családtag ${want} helyett`); } else p.miss = 0; } };
  const seen = new Set(); const once = (k, f) => { if (!seen.has(k)) { seen.add(k); f(); } };
  return {
    message(kind, p, pl) {
      if (kind === "Pay") { const w = p.m.get("why"), c = p.m.get("coins"); if (!Number.isInteger(c) || c < 0) errors.push("Rossz jutalom: " + c); if (w in n) n[w]++; pl.got = (pl.got ?? 0) + c; if (w === "good") pl.firstGood ??= time() - (pl.since ?? 0.5); if (w === "ground") { pl.firstGround ??= (n.firstGround.push(time() - (pl.since ?? 0.5)), 1); } }
      else if (kind === "Toast") { log(`  ${pl?.name ?? "mind"}: ${p.m.get("text")}`); if (/SUGAR/.test(p.m.get("text"))) n.rush++; if (pl && /^Wrong/.test(p.m.get("text"))) n.bad++; } else if (kind === "Card" && /GIFT/.test(p.m.get("small"))) { const id = pl.p.UserId, got = p.m.get("title"); n.gift++; if (gifts.has(id)) errors.push("Kétszer kapott napi ajándékot: " + id); gifts.add(id); if (got !== (RICH && id <= 6 && id % 2 ? "+100 COINS" : "+50 COINS")) errors.push(`Rossz ajándék: ${id} ${got}`); if (pl === players[0]) S.at(0.2, () => photo("gift")); } else if (kind === "Card") log(`[${pl?.name ?? "mind"}] ${p.m.get("title")}`);
      else if (kind === "Grounded") { log(`*** ${pl.name}: ${p.m.get("name")} GROUNDED`); if (pl === players[0]) { S.at(0.4, () => once("spin", () => photo("grounded"))); S.at(6, () => once("sulk", () => photo("sulk"))); } }
      else if (kind === "Report") { n.reports++; const r = [...p.m.get("rows").m.values()].map((x) => `${x.m.get("name")} ${x.m.get("grade")}`); for (const x of p.m.get("rows").m.values()) n.grades[x.m.get("grade")] = (n.grades[x.m.get("grade")] ?? 0) + 1; perDay.push(p.m.get("coins")); log(`${pl.name} bizonyítvány: ${r.join(", ")}, ${p.m.get("stars")} csillag, ${p.m.get("coins")} pénz`); if (p.m.get("rows").m.size < 2) errors.push("Hiányos bizonyítvány"); }
    },
    tick(dt) {
      if (closing) return; S.service("RunService").sig("RenderStepped").fire(dt); shop(); chaos();
      const p = attr("Phase"); if (p !== phase) { log("== " + p); if (p === "Day" && phase === "Report") days++; phase = p; const day = days; S.at(p === "Report" ? 2 : 3.5, () => { if (days === day && attr("Phase") === p) photo(p.toLowerCase()); }); }
      if (time() > nextLook) { nextLook = time() + 0.5; if (map()) check(); }
      const first = players[0], hud = first?.find("PlayerGui")?.find("HomeGui"); if (hud?.find("Choices").p.Visible && time() > 5) once("buttons", () => photo("buttons")); if (flag("openshop") && hud && time() > 6) once("shop", () => { const g = first.find("PlayerGui").find("ShopGui"); g.find("Open").ev.Activated.fire(); photo("shop"); g.find("Close", true).ev.Activated.fire(); });
      if (first && time() > 3) { for (const m of mine(first)) { if (m.attrs.Options && flat(pos(rootOf(m)), pos(rootOf(first.p.Character))) < 12) { const k = m.attrs.Options === "back" ? "back" : m.attrs.Options === "ground" ? "bigbutton" : "choice"; once(k, () => S.at(0.12, () => photo(k))); } if (m.attrs.Act === "lamp") once("lamp" + m.name + days, () => { n.lamp++; photo("lamp"); }); } }
      for (const pl of players) { if (pl.attrs.Home && !pl.housed) { pl.housed = time(); pl.joinPhase = `${p} ${attr("TimeLeft")}`; } if (alive(pl)) bot(pl, dt); }
      for (const m of actors()) { const h = m.find("Humanoid"), root = rootOf(m); if (m.attrs.Options) { const o = players.find((q) => q.attrs.Home === m.attrs.House); if (o && !o.fun) { o.fun = 1; const wait = time() - Math.max(o.housed ?? 0, 0.5); n.firstFun.push(wait); if (wait > 12) late[o.joinPhase] = Math.max(late[o.joinPhase] ?? 0, wait); } } if (h.goal && !root.p.Anchored) { const y = pos(root).Y; walk(root, h.goal, h.p.WalkSpeed, dt); if (pos(root).Y !== y) S.pivot(m, new S.CF(new V3(pos(root).X, y, pos(root).Z), root.p.CFrame.LookVector)); } }
    },
    done() { if (days < DAYS) return false; if (!closing) { closing = time() + 4; for (const pl of [...players]) { final.push([pl.p.UserId, { ...pl.attrs }, pl.since]); if (pl !== players[0]) leave(pl); } S.services.Players.ev.PlayerRemoving.fire(players[0]); } return time() > closing; },
    finish() {
      const avg = (l) => l.length ? (l.reduce((a, b) => a + b, 0) / l.length).toFixed(1) : "-";
      console.log(`${process.argv.slice(4).join(" ")}\n  ${days} nap, ${final.length} játékos: jó ${n.good}, rossz ${n.bad}, GROUNDED ${n.ground}, éjjel elkapva ${n.catch}, lámpa ${n.lamp}, segítség ${n.help}, vásárlás ${n.bought}, kilépett ${n.left}, meghalt ${n.died}`);
      console.log(`  küldetés ${n.quest}, cukorroham ${n.rush}, napi ajándék ${n.gift}, rosszaságok ${JSON.stringify(n.deeds)}\n  első rosszaság ${avg(n.firstFun)} mp (legkésőbb ${Math.max(0, ...n.firstFun).toFixed(1)}), első GROUNDED ${avg(n.firstGround)} mp, napi pénz ${avg(perDay)}, jegyek ${JSON.stringify(n.grades)}; 12 mp-nél többet várt: ${JSON.stringify(late)}`);
      if (!LAZY && !n.quest || !n.gift) errors.push("Nem volt küldetés vagy ajándék"); if (RICH && !CHAOS) for (const d of Object.keys(FIX)) if (!n.deeds[d]) errors.push("Sosem fordult elő: " + d);
      if (!n.reports || (!LAZY && (!n.good || !n.ground))) errors.push("Nem történt meg minden fontos dolog");
      if (!S.NOSAVE) for (const [id, a, since] of final) { if (time() - (since ?? 0) < 7) continue; const s = store["player_" + id] ?? { coins: 0, stars: 0, days: 0, levels: {} }; if ( s.coins !== a.Coins || s.stars !== a.Stars || s.days !== a.Days || IDS.some((i) => (s.levels[i] ?? 0) !== a["Up_" + i])) errors.push(`Hibás mentés: ${id} ${JSON.stringify(s)} / ${JSON.stringify(a)}`); }
      const steps = {}; for (const e of S.sent) { const k = e[0] === "step" ? "lépés " + e[2] : e[2]; steps[k] = (steps[k] ?? 0) + 1; } console.log("  mérés: " + JSON.stringify(steps));
    },
  };
}
