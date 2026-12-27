// Botok és ellenőrzések a Feed the Giant Hamster! játékhoz:
//   node tools/sim/run.mjs --game hamster [--players N] [--launches N] [--idle 0-100] [--seed N] [--verbose]
//   --chaos       menet közben érkeznek, kilépnek, visszajönnek és meghalnak
//   --stage N     ekkora hörcsöggel indul;  --species N  ilyen fajtával;  --upgrades N  ennyi szinttel mindenből
//   --resume      félkész, elmentett hörcsöggel lép be az első játékos
//   --until N     legfeljebb ennyi másodpercig fut (képekhez);  --shop  nyitva a bolt
// Az "idle" azt mondja meg, az idő hány százalékában bámészkodik egy bot (alapból 25).
export default function hamster(S) {
  const { players, workspace, store, errors, V3, pos, rootOf, flat, route, walk, random, arg, log, time } = S;
  const flag = (n) => process.argv.includes("--" + n), LAUNCHES = arg("launches", 1), IDLE = arg("idle", 25) / 100, CHAOS = flag("chaos"), UNTIL = arg("until", 0);
  const attr = (k) => workspace.attrs[k], heart = S.service("RunService").sig("Heartbeat"), fmt = (s) => `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}`;
  const COSTS = { bag: [8, 1.75, 15], speed: [15, 2.15, 10], sauce: [25, 1.85, 30], magnet: [40, 2.4, 8], helper: [150, 2.7, 8] }; // egyezzen a Config.Upgrades-szel
  const FOODS = { seed: 1, carrot: 3, cheese: 8, pizza: 20, donut: 48, nut: 60 }, PLACE = { carrot: 2, cheese: 3, pizza: 5, donut: 7 };
  const stats = { events: {}, cards: [], bought: 0, joined: 0, left: 0, died: 0, stars: 0, pushed: 0 }; let marks = [], launches = 0, stage = 0, mode = "", lastHeight = 0, bornAt = 0, tick = 0, closing = 0, dumps = 0, final = [];
  if (arg("stage", 0)) workspace.attrs.StartStage = arg("stage", 0); if (arg("species", 0)) workspace.attrs.StartSpecies = arg("species", 0);
  const L = arg("upgrades", 0); if (L) for (let i = 1; i <= 12; i++) store["player_" + i] = { coins: 0, stars: 0, bites: 200, levels: Object.fromEntries(Object.entries(COSTS).map(([k, c]) => [k, Math.min(L, c[2])])) };
  if (flag("resume")) store.player_1 = { coins: 77, stars: 2, bites: 500, levels: { bag: 3 }, pet: { species: 2, food: 700, age: 31.5 } };
  const event = () => S.service("ReplicatedStorage").find("HamsterEvent"), level = (pl, id) => pl.attrs["Level_" + id] ?? 0, price = (id, n) => { const p = COSTS[id][0] * COSTS[id][1] ** n; return p < 100 ? Math.floor(p + .5) : Math.floor(p / 10 + .5) * 10; };
  const capacity = (pl) => 5 + 3 * level(pl, "bag"), radius = () => attr("Height") * 0.42;
  const go = (pl, goal, dt) => { const root = rootOf(pl.p.Character); if (!pl.path?.length || flat(pl.goal, goal) > 1 || time() > pl.replan) { pl.goal = goal; pl.replan = time() + 2; pl.path = route(pos(root), goal); if (!pl.path) { errors.push(`${time().toFixed(1)}: a bot nem ér oda: (${goal.X.toFixed(0)}, ${goal.Z.toFixed(0)}) innen (${pos(root).X.toFixed(0)}, ${pos(root).Z.toFixed(0)})`); return; } } while (pl.path.length > 1 && flat(pl.path[0], pos(root)) < 1.2) pl.path.shift(); walk(root, pl.path[0], pl.p.Character.find("Humanoid").p.WalkSpeed, dt); };
  const foods = () => workspace.find("Map").find("Foods").kids.map((k) => ({ k, kind: k.attrs.Kind, at: pos(k.kids[0]) }));
  let menu = [], menuAt = -1;
  function bot(pl, dt) {
    const root = rootOf(pl.p.Character); if (!root || pl.p.Character.find("Humanoid").p.Health <= 0) return; const here = pos(root), now = time(), bag = pl.attrs.Bag ?? 0;
    if (now < (pl.stun ?? 0)) return; if (now > (pl.mood ?? 0)) { pl.mood = now + 4; if (random() < IDLE) { pl.stun = now + 4; return; } }
    // vásárlás: néha ránéz a boltra, és megveszi a legolcsóbbat (helyetteset, ha már sok van belőle)
    if (now > (pl.shopAt ?? 4)) { pl.shopAt = now + 3 + random() * 5; const can = Object.keys(COSTS).filter((id) => level(pl, id) < COSTS[id][2]).sort((a, b) => price(a, level(pl, a)) - price(b, level(pl, b)))[0];
      if (can && pl.attrs.Coins >= price(can, level(pl, can))) { const before = level(pl, can); event().ev.OnServerEvent.fire(pl, "Buy", can); if (pl.attrs.Loaded && level(pl, can) !== before + 1) errors.push(`${pl.name}: nem sikerült megvenni: ${can}`); stats.bought++; pl.firstBuy ??= now - pl.since; pl.shopAt = now + 1.2; }
      if (random() < 0.05) for (const junk of [["Buy", "x"], ["Buy"], [5, {}], []]) event().ev.OnServerEvent.fire(pl, ...junk); }
    if (menuAt !== tick) { menu = foods(); menuAt = tick; }
    const wantHome = bag >= capacity(pl) || pl.home; if (wantHome) { pl.home = bag > 0; const d = Math.hypot(here.X, here.Z), r = radius() + 6; if (attr("Mode") === "Roll" || attr("Mode") === "Launch") { if (d < 52) go(pl, new V3(here.X < 0 ? -41 : 41, 3, here.Z < 0 ? -41 : 41), dt); return; } if (d > r) go(pl, new V3(here.X * r / d, 3, here.Z * r / d), dt); return; }
    if (!pl.target || pl.target.k.parent === null || now > pl.aim) { pl.aim = now + 1.5; const left = capacity(pl) - bag; let best = -1; pl.target = null; for (const f of menu) { const d = flat(f.at, here), score = FOODS[f.kind] * (f.kind === attr("Craving") ? 3 : 1) / (d + 6 + flat(f.at, new V3()) / left); if (score > best) { best = score; pl.target = f; } } }
    if (pl.target) go(pl, new V3(pl.target.at.X, 3, pl.target.at.Z), dt); else if (bag) pl.home = true;
  }
  // --- jövés-menés
  let nextChaos = 20, nextId = 50; const gone = [], present = (id) => players.some((p) => p.p.UserId === id);
  const join = (id) => { S.addPlayer(id); const pl = players.at(-1); pl.since = time(); stats.joined++; log(`+++ ${pl.name}`); const s = store["player_" + id]; if (s) S.at(4, () => { if (!players.includes(pl) || S.NOSAVE || flag("flaky")) return; if (pl.attrs.Stars < s.stars || Object.keys(COSTS).some((k) => level(pl, k) < (s.levels?.[k] ?? 0))) errors.push(`${pl.name}: elveszett a haladása`); }); };
  const leave = (pl) => { log(`--- ${pl.name}`); stats.left++; gone.push(pl.p.UserId); players.splice(players.indexOf(pl), 1); S.services.Players.ev.PlayerRemoving.fire(pl); const c = pl.p.Character; if (c) { for (const k of c.desc()) k.dead = true; c.dead = true; c.setParent(null); } pl.p.Character = undefined; pl.setParent(null); };
  const chaos = () => { if (!CHAOS || time() < nextChaos) return; nextChaos = time() + 5 + random() * 25; const other = players.slice(1), one = other[Math.floor(random() * other.length)], dice = random();
    if (players.length < 2 || dice < 0.45 && players.length < 8) { const back = gone.findIndex((id) => !present(id)); if (back >= 0 && random() < 0.6) { const id = gone.splice(back, 1)[0]; S.at(2, () => { if (!present(id)) join(id); }); } else join(nextId++); } else if (dice < 0.8) leave(one); else { const h = one.p.Character?.find("Humanoid"); if (h) { h.p.Health = 0; stats.died++; S.at(5, () => { if (players.includes(one)) S.loadCharacter(one); }); } } };
  const photo = (label) => { if (S.DUMP) S.writeFileSync(`${S.DUMP}/${String(dumps++).padStart(2, "0")}-${label}.json`, JSON.stringify({ label, map: S.tree(workspace.find("Map")), people: players.map((p) => S.tree(p.p.Character)), lighting: S.tree(S.service("Lighting")), gui: S.tree(players[0].find("PlayerGui")) })); };
  const soon = (s, label) => S.DUMP && S.at(s, () => photo(label));
  const check = () => {
    const h = attr("Height"), now = time(); if (!(h > 0 && h < 60)) errors.push("Rossz magasság: " + h); if (h < lastHeight - 0.001 && attr("Mode") !== "Arrive" && now - bornAt > 5) errors.push(`${now.toFixed(1)}: összement: ${lastHeight} -> ${h}`); lastHeight = h;
    const hull = workspace.find("Map").find("Hull"); if (Math.abs(hull.p.Size.Y / 2 - radius()) > 0.05) errors.push("A test és a méret nem egyezik");
    for (const f of foods()) { if ((PLACE[f.kind] ?? 1) > attr("Stage")) errors.push("Étel egy zárt környéken: " + f.kind); if (Math.max(Math.abs(f.at.X), Math.abs(f.at.Z)) > 107) errors.push("Étel a pályán kívül"); }
    for (const pl of players) { const a = pl.attrs; if (!(a.Coins >= 0) || !Number.isInteger(a.Coins)) errors.push("Rossz pénz: " + a.Coins); if (a.Bag > capacity(pl)) errors.push("Túltelt zsák"); const c = pl.p.Character; if (c && now - pl.since > 2 && c.find("Humanoid").p.Health > 0 && now > (pl.stun ?? 0)) { const packs = c.kids.filter((k) => k.name === "Pack").length, shown = c.kids.filter((k) => k.name === "Food").length; if (packs !== 1 || shown !== Math.min(14, a.Bag)) errors.push(`${pl.name}: a zsák nem egyezik (${packs}, ${shown}/${a.Bag})`);
      const p = pos(rootOf(c)); for (const [k, st] of Object.entries(PLACE)) { const [u, along] = { carrot: [p.Z, p.X], cheese: [p.Z, -p.X], pizza: [p.X, -p.Z], donut: [p.X, p.Z] }[k]; if (attr("Mode") === "Idle" && Math.abs(u) < 30 && along > 58 && attr("Stage") < st) errors.push(`${pl.name} zárt környéken ragadt: ${k}`); } } }
  };
  return {
    message(kind, p, pl) {
      if (kind === "Card") { log(`[${pl?.name ?? "mind"}] ${p.m.get("small")} | ${p.m.get("title")} | ${p.m.get("text")}`); if (p.m.get("title") === "+1 STAR") stats.stars++; }
      else if (kind === "Toast") log(`  ${pl?.name ?? "mind"}: ${p.m.get("text")}`); else if (kind === "Push") { stats.pushed++; pl.stun = time() + 1.5; const v = p.m.get("velocity"); if (!(v.Magnitude > 10 && v.Magnitude < 200)) errors.push("Rossz lökés"); }
    },
    tick(dt) {
      if (closing) return; tick++; for (const pl of players) pl.since ??= time(); if (tick % (S.DUMP ? 1 : 5) === 0) heart.fire(S.DUMP ? dt : dt * 5);
      if (!attr("Mode")) return; chaos();
      if (attr("Craving") && attr("Craving") !== this.craving) { stats.events.Craving = (stats.events.Craving ?? 0) + 1; soon(2, "craving"); } this.craving = attr("Craving");
      if (attr("Hungry") && !this.hungry) stats.events.Hungry = (stats.events.Hungry ?? 0) + 1; this.hungry = attr("Hungry");
      if (attr("Mode") !== mode) { const old = mode; mode = attr("Mode"); if (mode !== "Idle") stats.events[mode] = (stats.events[mode] ?? 0) + 1; if (mode === "Launch") { launches++; marks.push(["KILÖVÉS", time() - bornAt, attr("Day")]); } if (mode === "Arrive") { bornAt = time(); lastHeight = 0; stage = 0; }
        if (mode !== "Idle") for (const s of { Launch: [2, 5], Roll: [1, 4], Burp: [1.8], Yawn: [1.5], Arrive: [1.4] }[mode] ?? []) soon(s, `${mode.toLowerCase()}${s}`); if (old === "Arrive" && launches >= LAUNCHES) this.over = time() + 3; }
      if (attr("Stage") !== stage && mode !== "Launch") { stage = attr("Stage"); marks.push([`${stage}. méret`, time() - bornAt, attr("Day")]); log(`=== ${stage}. méret, ${fmt(time() - bornAt)}`); soon(1.5, `stage${stage}-card`); soon(6, `stage${stage}`); }
      if (tick % 10 === 0) check(); for (const pl of [...players]) bot(pl, dt);
      if (flag("shop") && time() > 3) { const p = players[0].find("PlayerGui").find("HamsterGui"); if (!p.find("Panel").p.Visible) { p.find("Shop").ev.Activated.fire(); p.find("Panel").sig(".Visible").fire(); } }
    },
    done() { if (UNTIL ? time() < UNTIL : !this.over || time() < this.over) return false; if (!closing) { closing = time() + 4; for (const pl of [...players]) { final.push([pl.p.UserId, { ...pl.attrs }, pl]); if (pl !== players[0]) leave(pl); } S.services.Players.ev.PlayerRemoving.fire(players[0]); } return time() > closing; },
    finish() {
      console.log(`${process.argv.slice(4).filter((a) => a !== "--verbose").join(" ")}\n  ${final.length} játékos a végén, ${launches} kilövés, ${stats.stars} csillag, ${stats.bought} vásárlás, ${stats.pushed} lökés, események: ${JSON.stringify(stats.events)}${CHAOS ? `, érkezett ${stats.joined}, kilépett ${stats.left}, meghalt ${stats.died}` : ""}`);
      console.log("  tempó (perc:mp, nap): " + marks.map(([n, t, d]) => `${n} ${fmt(t)} (${d})`).join(", ")); console.log("  első fejlesztés: " + final.map(([, , pl]) => pl.firstBuy ? Math.round(pl.firstBuy) + " mp" : "-").join(", ") + " | a végén: " + final.map(([, a]) => `${a.Coins} pénz, szintek ${Object.keys(COSTS).map((k) => a["Level_" + k]).join("/")}`).slice(0, 2).join("; "));
      if (!UNTIL && launches < LAUNCHES) errors.push("Nem jutott el a kilövésig");
      if (!S.NOSAVE && !flag("flaky")) for (const [id, a, pl] of final) { if (time() - pl.since < 8 || !a.Bites && !a.Coins) continue; const s = store["player_" + id]; if (!s || s.coins !== a.Coins || s.stars !== a.Stars || s.bites !== a.Bites || Object.keys(COSTS).some((k) => (s.levels?.[k] ?? 0) !== a["Level_" + k]) || !(s.pet?.species >= 1)) errors.push(`Hibás mentés: ${id} ${JSON.stringify(s)} / ${JSON.stringify(a)}`); }
      if (flag("resume") && attr("Species") < 2) errors.push("Nem folytatta a mentett hörcsögöt");
      const kinds = {}; for (const e of S.sent) { const k = e[0] === "step" ? "lépés " + e[2] : e[2]; kinds[k] = (kinds[k] ?? 0) + 1; } console.log("  mérés: " + JSON.stringify(kinds).slice(0, 300));
    },
  };
}
