// Botok és ellenőrzések a Wrongwick játékhoz:
//   node tools/sim/run.mjs --game town [--rule 1-5] [--days N] [--players N] [--clumsy 0-100] [--seed N] [--verbose]
// A "clumsy" az ügyetlen botok aránya: ők szándékosan megszegik a szabályt.
export default function town(S) {
  const { players, workspace, store, errors, V3, pos, rootOf, flat, route, walk, random, arg, log, time } = S;
  const DAYS = arg("days", 5), CLUMSY = arg("clumsy", 30) / 100, RULE = arg("rule", 0);
  const per = {}, reasons = {}; let days = 0, phase = "", title = "", dumps = 0, dayStart = 0, longest = 0;
  if (RULE) workspace.attrs.Rule = RULE;
  const actors = () => workspace.find("Map")?.find("Actors"), attr = (k) => workspace.attrs[k];
  const lamps = () => workspace.find("Map").kids.filter((k) => /^Lamp\d/.test(k.name)).map((k) => ({ at: pos(k.find("Pole")), lit: k.find("Pool").p.Transparency < 1 }));
  const go = (pl, goal, dt) => { const root = rootOf(pl.p.Character); if (!pl.path?.length || !pl.goal || flat(pl.goal, goal) > 2 || time() > pl.replan) { pl.goal = goal; pl.replan = time() + 1.5; pl.path = route(pos(root), goal); if (!pl.path) { errors.push(`A bot nem ér oda: (${goal.X.toFixed(0)}, ${goal.Z.toFixed(0)}) innen (${pos(root).X.toFixed(0)}, ${pos(root).Z.toFixed(0)})`); return; } } while (pl.path.length > 1 && flat(pl.path[0], pos(root)) < 0.8) pl.path.shift(); walk(root, pl.path[0], 16, dt); };
  const halt = (pl) => { rootOf(pl.p.Character).p.AssemblyLinearVelocity = new V3(); };
  const wander = (pl, dt) => { const here = pos(rootOf(pl.p.Character)); if (!pl.roam || flat(pl.roam, here) < 3) { const l = actors().kids.filter((k) => k.name === "Letter"); pl.roam = l.length ? pos(l[Math.floor(random() * l.length)]) : new V3(random() * 80 - 40, 3, 42); } go(pl, pl.roam, dt); };
  const press = (q, pl) => { if (q.p.Enabled) q.ev.Triggered.fire(pl); };

  const play = {
    "NEVER STAND STILL": (pl, dt) => { if (attr("Freeze") ? !pl.clumsy || pl.stopper : pl.stopper && time() - dayStart > 12) halt(pl); else wander(pl, dt); },
    "NO SHADOWS AFTER 8 PM": (pl, dt) => { if (pl.clumsy) { go(pl, new V3(22, 3, 24), dt); return; }
      const here = pos(rootOf(pl.p.Character)), w = pos(rootOf(actors().find("Warden"))), L = lamps().filter((l) => l.lit).map((l) => l.at); const safe = (p) => L.every((l) => flat(l, p) > 12.5) && flat(w, p) > 16;
      if (pl.roam && !safe(pl.roam)) pl.roam = null; if (!pl.roam && !safe(here)) { let best = 1e9; for (let i = 0; i < 80; i++) { const p = new V3(random() * 100 - 50, 3, random() * 100 - 50); if (Math.hypot(p.X, p.Z) < 12 || !safe(p)) continue; const d = flat(p, here); if (d < best) { best = d; pl.roam = p; } } }
      if (pl.roam && flat(pl.roam, here) > 1.5) go(pl, pl.roam, dt); else halt(pl); },
    "EVERYONE MUST SMILE": (pl, dt) => { const near = Math.min(...actors().kids.filter((k) => k.name === "Smiler").map((k) => flat(pos(rootOf(k)), pos(rootOf(pl.p.Character))))); const want = near < 18 && !pl.clumsy;
      if (want !== !!pl.attrs.Smile && time() > (pl.press ?? 0)) { pl.press = time() + 0.3; S.service("ReplicatedStorage").find("TownEvent").ev.OnServerEvent.fire(pl, "Smile", want); } if (near < 22 && !pl.clumsy) { const s = actors().kids.filter((k) => k.name === "Smiler").map((k) => pos(rootOf(k))); const away = [...Array(12)].map(() => new V3(random() * 90 - 45, 3, random() < .5 ? 42 : -42)).sort((a, b) => Math.min(...s.map((q) => flat(q, b))) - Math.min(...s.map((q) => flat(q, a))))[0]; if (!pl.roam || flat(pl.roam, pos(rootOf(pl.p.Character))) < 3) pl.roam = away; go(pl, pl.roam, dt); } else wander(pl, dt); },
    "NEVER KNOCK TWICE": (pl, dt) => { const houses = workspace.find("Map").kids.filter((k) => /^House\d/.test(k.name)); pl.seen ??= new Set(); if (time() < (pl.wait ?? 0)) return;
      if (pl.seen.size >= 8 && !pl.clumsy) return wander(pl, dt); const here = pos(rootOf(pl.p.Character)); const next = pl.clumsy && pl.seen.size >= 2 ? houses.find((h) => pl.seen.has(h.name)) : houses.filter((h) => !pl.seen.has(h.name)).sort((a, b) => flat(pos(a.find("Handle")), here) - flat(pos(b.find("Handle")), here))[0];
      const h = next.find("Handle"); if (flat(pos(h), here) < 7) { pl.seen.add(next.name); pl.wait = time() + 1.2; press(h.find("ProximityPrompt"), pl); } else go(pl, pos(h), dt); },
    "ONE NEIGHBOUR ISN'T HUMAN": (pl, dt) => { const all = actors().kids.filter((k) => /^Neighbour/.test(k.name)); const odd = all.filter((k) => !k.find("Eye") || k.scale > 1 || k.find("Humanoid").p.DisplayName === "Human" || k.find("Eye").p.Color.r > 200); if (odd.length !== 1) errors.push(`Nem pontosan egy gyanús szomszéd van: ${odd.length}`);
      if (/^You found/.test(pl.attrs.Goal) || time() - dayStart < pl.think) return wander(pl, dt); const t = pl.clumsy ? all.find((k) => k !== odd[0]) : odd[0]; if (pl.lazy) return wander(pl, dt); if (flat(pos(rootOf(t)), pos(rootOf(pl.p.Character))) < 7) press(rootOf(t).find("ProximityPrompt"), pl); else go(pl, pos(rootOf(t)), dt); },
  };
  const photo = (label) => { if (S.DUMP) S.writeFileSync(`${S.DUMP}/${String(dumps++).padStart(2, "0")}-${label}.json`, JSON.stringify({ label, map: S.tree(workspace.find("Map")), people: players.map((p) => S.tree(p.p.Character)), lighting: S.tree(S.service("Lighting")), gui: S.tree(players[0].find("PlayerGui")) })); };
  const shots = new Set();
  return {
    message(kind, p, pl) {
      if (kind === "Card") { log(`[${pl?.name ?? "mind"}] ${p.m.get("small")} | ${p.m.get("title")} | ${p.m.get("text")}`); if (p.m.get("title") === "YOU SURVIVED") per[title].won++; }
      else if (kind === "Toast") log(`  ${pl?.name ?? "mind"}: ${p.m.get("text")}`);
      else if (kind === "Caught") { per[title].lost++; const r = p.m.get("reason"); reasons[r] = (reasons[r] ?? 0) + 1; log(`*** ${pl.name}: ${r}`); pl.takenAt = time(); }
    },
    tick(dt) {
      const p = attr("Phase");
      if (p !== phase) {
        if (p === "Break" && phase) { days++; if (actors().kids.length) errors.push("Ottmaradt a pályán: " + actors().kids.map((k) => k.name)); if (attr("Hunter") || attr("CanSmile") || attr("Freeze")) errors.push("Bent maradt egy állapot a nap végén"); for (const pl of players) if (pos(rootOf(pl.p.Character)).Y > 10 && time() - (pl.takenAt ?? 0) > 3) errors.push(pl.name + " a toronyban ragadt"); }
        if (p === "Round") { title = attr("RuleTitle"); per[title] ??= { won: 0, lost: 0 }; dayStart = time(); for (const pl of players) Object.assign(pl, { clumsy: random() < CLUMSY, stopper: random() < 0.5 && CLUMSY > 0, lazy: random() < CLUMSY / 3, think: 5 + random() * 25, seen: null, roam: null, path: null, wait: 0 }); for (const pl of players) if (!pl.clumsy) pl.stopper = false; }
        if (p === "Result") longest = Math.max(longest, time() - dayStart); phase = p; if (p && p !== "Round") setTimeoutPhoto = [time() + 1.2, p.toLowerCase()];
      }
      if (setTimeoutPhoto && time() > setTimeoutPhoto[0]) { photo(setTimeoutPhoto[1]); setTimeoutPhoto = null; }
      for (const k of [10, 32, 45]) if (p === "Round" && time() - dayStart > k && !shots.has(days + "/" + k)) { shots.add(days + "/" + k); photo(`${title.split(" ").at(-1).toLowerCase()}${k}`); }
      if (p === "Round") for (const pl of players) { const root = rootOf(pl.p.Character); if (!pl.attrs.Alive || root.p.Anchored) { if (!pl.attrs.Alive && !root.p.Anchored && time() - pl.takenAt > 3 && pos(root).Y < 20) errors.push(pl.name + " kiesett, de nincs a toronyban"); continue; } play[title](pl, dt); }
      else for (const pl of players) if (rootOf(pl.p.Character)) halt(pl);
      for (const npc of actors()?.kids.filter((k) => k.cls === "Model") ?? []) { const h = npc.find("Humanoid"), root = rootOf(npc); if (h.goal && !root.p.Anchored) { const y = pos(root).Y; walk(root, h.goal, h.p.WalkSpeed, dt); } }
    },
    done: () => days >= DAYS,
    finish() {
      console.log(`${DAYS} nap, ${players.length} játékos, seed ${arg("seed", 1)}, leghosszabb kör ${longest.toFixed(0)} mp`);
      for (const [t, r] of Object.entries(per)) console.log(`  ${t}: túlélte ${r.won}, elvitték ${r.lost}`); for (const [r, n] of Object.entries(reasons)) console.log(`     ${n}x ${r}`);
      if (!S.NOSAVE) for (const pl of players) { const s = store["player_" + pl.p.UserId]; if (pl.attrs.Coins > 0 && (!s || s.coins > pl.attrs.Coins || s.coins < pl.attrs.Coins * 0.5 || s.best !== pl.attrs.Best)) errors.push(`Hibás mentés: ${pl.name} ${JSON.stringify(s)} / ${pl.attrs.Coins}`); }
    },
  };
}
let setTimeoutPhoto = null;
