// Botok és ellenőrzések a Wrongwick játékhoz:
//   node tools/sim/run.mjs --game town [--rule 1-5] [--days N] [--players N] [--clumsy 0-100] [--seed N] [--verbose]
// A "clumsy" az ügyetlen botok aránya: ők szándékosan megszegik a szabályt.
//   --chaos       menet közben érkeznek, kilépnek, visszajönnek és meghalnak, van, aki videós linkről jön
//   --links       (a --chaos mellé) mindenki videós linkről jön, a 4. vagy az 5. szabályért
//   --wear        mentett ruhákkal és nyitott bolttal indul (képernyőképekhez)
//   --lag 0.15    ennyi másodperc késéssel látja a szerver a játékosokat, néha fél-egy másodpercre megakadva
export default function town(S) {
  const { players, workspace, store, errors, V3, pos, rootOf, flat, route, walk, random, arg, log, time } = S;
  const DAYS = arg("days", 5), CLUMSY = arg("clumsy", 30) / 100, RULE = arg("rule", 0), CHAOS = process.argv.includes("--chaos"), LAG = arg("lag", 0), REACT = 0.3;
  const stats = { late: 0, watched: 0, left: 0, died: 0, wishes: 0 }, unfair = {}, waits = []; let frozen = [0, false], yesterday = 0;
  const per = {}, reasons = {}; let days = 0, phase = "", title = "", dumps = 0, dayStart = 0, longest = 0;
  if (RULE) workspace.attrs.Rule = RULE;
  const actors = () => workspace.find("Map")?.find("Actors"), attr = (k) => workspace.attrs[k];
  const lamps = () => workspace.find("Map").kids.filter((k) => /^Lamp\d/.test(k.name)).map((k) => ({ at: pos(k.find("Pole")), lit: k.find("Pool").p.Transparency < 1 }));
  const go = (pl, goal, dt) => { const root = rootOf(pl.p.Character); if (!pl.path?.length || !pl.goal || flat(pl.goal, goal) > 2 || time() > pl.replan) { pl.goal = goal; pl.replan = time() + 1.5; pl.path = route(pos(root), goal); if (!pl.path) { errors.push(`A bot nem ér oda: (${goal.X.toFixed(0)}, ${goal.Z.toFixed(0)}) innen (${pos(root).X.toFixed(0)}, ${pos(root).Z.toFixed(0)})`); return; } } while (pl.path.length > 1 && flat(pl.path[0], pos(root)) < 0.8) pl.path.shift(); walk(root, pl.path[0], 16, dt); };
  const halt = (pl) => { rootOf(pl.p.Character).p.AssemblyLinearVelocity = new V3(); };
  const wander = (pl, dt) => { const here = pos(rootOf(pl.p.Character)); if (!pl.roam || flat(pl.roam, here) < 3) { const l = actors().kids.filter((k) => k.name === "Letter"); pl.roam = l.length ? pos(l[Math.floor(random() * l.length)]) : new V3(random() * 80 - 40, 3, 42); } go(pl, pl.roam, dt); };
  const press = (q, pl) => { if (q.p.Enabled) q.ev.Triggered.fire(pl); };

  // --- késés: a szerver a játékos korábbi helyét látja; ha a szerver máshová tette, onnan folytatja
  const lagIn = (pl, root) => { if (!LAG) return; if (pl.shown && flat(pl.shown.Position, pos(root)) < 0.01 && Math.abs(pl.shown.Position.Y - pos(root).Y) < 0.01) S.pivot(pl.p.Character, pl.real); else pl.trail = []; };
  const lagOut = (pl, root) => { if (!LAG) return; const now = time(); pl.real = root.p.CFrame; pl.trail.push([now, pl.real]); if (now > (pl.stallAt ?? now + 1e9)) { pl.stallEnd = now + 0.4 + random() * 0.6; pl.stallAt = pl.stallEnd + 5 + random() * 8; } pl.stallAt ??= now + random() * 8;
    if (now >= (pl.stallEnd ?? 0) || !pl.shown || pl.trail.length === 1) { while (pl.trail.length > 1 && pl.trail[1][0] <= now - LAG) pl.trail.shift(); pl.shown = pl.trail[0][1]; } S.pivot(pl.p.Character, pl.shown); };
  // --- bolt: véletlen vásárlás és átöltözés, hibás kérésekkel; a végén mindenki kilép, és a mentésnek egyeznie kell
  const ITEMS = ["thread", "hat", "lamplight", "mask", "shadow", "clock"], last = {}; let nextShop = 3, closing = 0, final = [];
  // --wear: az első három játékosnak mentett ruhája van, és az elsőnél nyitva a bolt (képekhez)
  const WEAR = process.argv.includes("--wear"); if (WEAR) ["hat", "mask", "clock"].forEach((id, i) => { const trail = ["thread", "lamplight", "shadow"][i]; store["player_" + (i + 1)] = { coins: 260, best: 7, owned: { [id]: true, [trail]: true }, wear: { Head: id, Trail: trail } }; });
  const shop = () => { if (WEAR) { const g = players[0]?.find("PlayerGui")?.find("ShopGui"); if (g && time() > 1 && !g.find("Panel").p.Visible && g.find("Open").p.Visible) g.find("Open").ev.Activated.fire(); return; } if (time() < nextShop || !players.length) return; nextShop = time() + 0.7; const pl = players[Math.floor(random() * players.length)], ask = [...ITEMS, ...ITEMS, "x", 5, undefined][Math.floor(random() * 15)]; S.service("ReplicatedStorage").find("TownEvent").ev.OnServerEvent.fire(pl, "Shop", ask);
    for (const p of players) { const a = p.attrs, own = (a.Owned ?? "").split(",").filter(Boolean), id = p.p.UserId; if (a.Coins < 0) errors.push("Mínusz pénz"); if (last[id]?.p === p && last[id].own.some((x) => !own.includes(x))) errors.push("Eltűnt egy megvett tárgy"); last[id] = { p, own }; for (const s of ["Head", "Trail"]) if (a[s] && !own.includes(a[s])) errors.push("Olyat visel, ami nincs meg neki");
      const c = p.p.Character; if (c && time() - (p.since ?? 0) > 1) { const worn = [...c.desc()].filter((k) => k.attrs.Outfit && !k.dead); if (worn.some((k) => /^(Hat|Mask|Clock)/.test(k.name)) !== !!a.Head || worn.filter((k) => k.cls === "Trail").length !== (a.Trail ? 1 : 0)) errors.push(`${p.name}: a ruha nem egyezik (${a.Head}/${a.Trail})`); } } };
  const lives = (pl) => pl.p.Character?.find("Humanoid").p.Health > 0;
  // --- jövés-menés
  const present = (id) => players.some((p) => p.p.UserId === id), LINKS = process.argv.includes("--links") ? ["4", "rule=5"] : [undefined, "3", "rule=2", "5", "99", "abc", "4".repeat(60)]; let nextChaos = 6, nextId = 100; const gone = [], outToday = new Set();
  const join = (id, launch) => { S.addPlayer(id, launch); const pl = players.at(-1), left = attr("TimeLeft"), was = attr("Phase"), rule = attr("RuleTitle"), day = days; const wish = launch && launch.length < 40 ? Number(launch.match(/\d+/)?.[0]) : 0; log(`+++ ${pl.name} érkezik (${was} ${left}, link: ${launch ?? "-"})`); pl.since = time(); if (wish >= 1 && wish <= 5) { pl.wish = wish; pl.wishDay = days; stats.wishes++; }
    S.at(1, () => { if (!players.includes(pl) || days !== day || !lives(pl)) return; const need = rule === "ONE NEIGHBOUR ISN'T HUMAN" ? 31 : 21; if (was === "Card" && pl.attrs.Alive && Object.keys(play).indexOf(rule) + 1 === pl.wish) { waits.push(0); pl.wish = 0; } if (was === "Round" && attr("Phase") === "Round") { if (outToday.has(id)) { if (pl.attrs.Alive) errors.push(`${pl.name} kiesett, mégis visszajött ugyanarra a napra`); } else if (left > need) { stats.late++; if (pl.attrs.Alive && Object.keys(play).indexOf(rule) + 1 === pl.wish) { waits.push(0); pl.wish = 0; } if (!pl.attrs.Alive) errors.push(`${time().toFixed(1)}: ${pl.name} nem szállt be (${left} mp volt hátra)`); } else if (left < need - 2) { stats.watched++; if (pl.attrs.Alive || pos(rootOf(pl.p.Character)).Y < 20) errors.push(`${pl.name} túl későn szállt be`); } } }); };
  const leave = (pl) => { log(`--- ${pl.name} kilép`); stats.left++; gone.push(pl.p.UserId); players.splice(players.indexOf(pl), 1); S.services.Players.ev.PlayerRemoving.fire(pl); const c = pl.p.Character; if (c) { for (const k of c.desc()) k.dead = true; c.dead = true; c.setParent(null); } pl.p.Character = undefined; pl.setParent(null); };
  const die = (pl) => { const c = pl.p.Character, h = c?.find("Humanoid"); if (!h || h.p.Health <= 0) return; log(`xxx ${pl.name} meghal`); stats.died++; h.p.Health = 0; if (attr("Phase") === "Round") outToday.add(pl.p.UserId); S.at(5, () => { if (players.includes(pl)) S.loadCharacter(pl); }); };
  const chaos = () => { if (!CHAOS || time() < nextChaos) return; nextChaos = time() + 2 + random() * 9; const other = players.slice(1), one = other[Math.floor(random() * other.length)], dice = random();
    if (players.length < 3 || dice < 0.45 && players.length < 9) { const back = gone.findIndex((id) => !present(id)); if (back >= 0 && random() < 0.5) join(gone.splice(back, 1)[0]); else join(nextId++, LINKS[Math.floor(random() * LINKS.length)]); } else if (dice < 0.8) leave(one); else die(one); };
  const seen = () => { if (!!attr("Freeze") !== frozen[2]) frozen = [time(), frozen[1], !!attr("Freeze")]; if (time() - frozen[0] > REACT + LAG) frozen[1] = frozen[2]; return frozen[1]; }; frozen[2] = false;
  const ready = (pl) => { Object.assign(pl, { round: days, clumsy: random() < CLUMSY, stopper: random() < 0.5 && CLUMSY > 0, lazy: random() < CLUMSY / 3, think: 5 + random() * 25, seen: null, roam: null, path: null, wait: 0, from: time() }); if (!pl.clumsy) pl.stopper = false; };

  const play = {
    "NEVER STAND STILL": (pl, dt) => { if (seen() ? !pl.clumsy || pl.stopper : pl.stopper && time() - pl.from > 12) halt(pl); else wander(pl, dt); },
    "NO SHADOWS AFTER 8 PM": (pl, dt) => { if (pl.clumsy) { go(pl, new V3(22, 3, 24), dt); return; }
      const here = pos(rootOf(pl.p.Character)), w = pos(rootOf(actors().find("Warden"))), L = lamps().filter((l) => l.lit).map((l) => l.at); const safe = (p) => L.every((l) => flat(l, p) > 12.5) && flat(w, p) > 16;
      if (pl.roam && !safe(pl.roam)) pl.roam = null; if (!pl.roam && !safe(here)) { let best = 1e9; for (let i = 0; i < 80; i++) { const p = new V3(random() * 100 - 50, 3, random() * 100 - 50); if (Math.hypot(p.X, p.Z) < 12 || !safe(p)) continue; const d = flat(p, here); if (d < best) { best = d; pl.roam = p; } } }
      if (pl.roam && flat(pl.roam, here) > 1.5) go(pl, pl.roam, dt); else halt(pl); },
    "EVERYONE MUST SMILE": (pl, dt) => { const near = Math.min(...actors().kids.filter((k) => k.name === "Smiler").map((k) => flat(pos(rootOf(k)), pos(rootOf(pl.p.Character))))); const want = near < 18 && !pl.clumsy;
      if (want !== !!pl.attrs.Smile && time() > (pl.press ?? 0)) { pl.press = time() + 0.3; S.service("ReplicatedStorage").find("TownEvent").ev.OnServerEvent.fire(pl, "Smile", want); } if (near < 22 && !pl.clumsy) { const s = actors().kids.filter((k) => k.name === "Smiler").map((k) => pos(rootOf(k))); const away = [...Array(12)].map(() => new V3(random() * 90 - 45, 3, random() < .5 ? 42 : -42)).sort((a, b) => Math.min(...s.map((q) => flat(q, b))) - Math.min(...s.map((q) => flat(q, a))))[0]; if (!pl.roam || flat(pl.roam, pos(rootOf(pl.p.Character))) < 3) pl.roam = away; go(pl, pl.roam, dt); } else wander(pl, dt); },
    "NEVER KNOCK TWICE": (pl, dt) => { const houses = workspace.find("Map").kids.filter((k) => /^House\d/.test(k.name)); pl.seen ??= new Set(); if (time() < (pl.wait ?? 0)) return;
      if (/^Done/.test(pl.attrs.Goal) && !pl.clumsy) return wander(pl, dt); const here = pos(rootOf(pl.p.Character)); const next = pl.clumsy && pl.seen.size >= 2 ? houses.find((h) => pl.seen.has(h.name)) : houses.filter((h) => !pl.seen.has(h.name)).sort((a, b) => flat(pos(a.find("Handle")), here) - flat(pos(b.find("Handle")), here))[0];
      const h = next.find("Handle"); if (flat(pos(h), here) < 7) { pl.seen.add(next.name); pl.wait = time() + 1.2; press(h.find("ProximityPrompt"), pl); } else go(pl, pos(h), dt); },
    "ONE NEIGHBOUR ISN'T HUMAN": (pl, dt) => { const all = actors().kids.filter((k) => /^Neighbour/.test(k.name)); const odd = all.filter((k) => !k.find("Eye") || k.scale > 1 || k.find("Humanoid").p.DisplayName === "Human" || k.find("Eye").p.Color.r > 200); if (odd.length !== 1) errors.push(`Nem pontosan egy gyanús szomszéd van: ${odd.length}`);
      if (/^You found/.test(pl.attrs.Goal) || time() - pl.from < pl.think) return wander(pl, dt); const t = pl.clumsy ? all.find((k) => k !== odd[0]) : odd[0]; if (pl.lazy) return wander(pl, dt); if (flat(pos(rootOf(t)), pos(rootOf(pl.p.Character))) < 7) press(rootOf(t).find("ProximityPrompt"), pl); else go(pl, pos(rootOf(t)), dt); },
  };
  const photo = (label) => { if (S.DUMP) S.writeFileSync(`${S.DUMP}/${String(dumps++).padStart(2, "0")}-${label}.json`, JSON.stringify({ label, map: S.tree(workspace.find("Map")), people: players.map((p) => S.tree(p.p.Character)), lighting: S.tree(S.service("Lighting")), gui: S.tree(players[0].find("PlayerGui")) })); };
  const shots = new Set();
  return {
    message(kind, p, pl) {
      if (kind === "Card") { log(`[${pl?.name ?? "mind"}] ${p.m.get("small")} | ${p.m.get("title")} | ${p.m.get("text")}`); if (p.m.get("title") === "YOU SURVIVED") per[title].won++; }
      else if (kind === "Toast") log(`  ${pl?.name ?? "mind"}: ${p.m.get("text")}`);
      else if (kind === "Caught") { per[title].lost++; const r = p.m.get("reason"); reasons[r] = (reasons[r] ?? 0) + 1; outToday.add(pl.p.UserId); if (!pl.clumsy && !pl.lazy && pl.round === days) unfair[r] = (unfair[r] ?? 0) + 1; if (time() - (pl.since ?? -99) < 5) errors.push(`${pl.name}: érkezés után ${(time() - pl.since).toFixed(1)} mp-cel elvitték`); if (CHAOS && random() < 0.4 && pl !== players[0]) S.at(random() * 2, () => { if (!players.includes(pl)) return; leave(pl); const id = pl.p.UserId; S.at(2, () => { if (!present(id)) { gone.splice(gone.indexOf(id), 1); join(id); } }); }); log(`*** ${pl.name}: ${r}`); pl.takenAt = time(); }
    },
    tick(dt) {
      if (closing) return; shop();
      const p = attr("Phase");
      if (p !== phase) {
        if (p === "Break" && phase) { days++; if (actors().kids.length) errors.push("Ottmaradt a pályán: " + actors().kids.map((k) => k.name)); if (attr("Hunter") || attr("CanSmile") || attr("Freeze")) errors.push("Bent maradt egy állapot a nap végén"); for (const pl of players) if (lives(pl) && pos(rootOf(pl.p.Character)).Y > 10 && time() - (pl.takenAt ?? 0) > 3) errors.push(`${time().toFixed(1)}: ${pl.name} a toronyban ragadt`); }
        if (p === "Card") { outToday.clear(); const today = Object.keys(play).indexOf(attr("RuleTitle")) + 1; const asked = players.filter((pl) => pl.wish && pl.wish !== yesterday && time() - pl.since > 0.2).map((pl) => pl.wish); if (!RULE && asked.length && !asked.includes(today)) errors.push(`${time().toFixed(1)}: a videós kérések (${asked}) helyett a ${today}. szabály jött`); yesterday = today; for (const pl of players) if (pl.wish === today) { waits.push(days - pl.wishDay); pl.wish = 0; } }
        if (p === "Round") { title = attr("RuleTitle"); per[title] ??= { won: 0, lost: 0 }; dayStart = time(); for (const pl of players) ready(pl); }
        if (p === "Result") longest = Math.max(longest, time() - dayStart); phase = p; if (p && p !== "Round") setTimeoutPhoto = [time() + 1.2, p.toLowerCase()];
      }
      if (setTimeoutPhoto && time() > setTimeoutPhoto[0]) { photo(setTimeoutPhoto[1]); setTimeoutPhoto = null; }
      for (const k of [10, 32, 45]) if (p === "Round" && time() - dayStart > k && !shots.has(days + "/" + k)) { shots.add(days + "/" + k); photo(`${title.split(" ").at(-1).toLowerCase()}${k}`); }
      chaos(); seen();
      if (p === "Round") for (const pl of [...players]) { const root = rootOf(pl.p.Character); if (!root || pl.p.Character.find("Humanoid").p.Health <= 0) continue; if (!pl.attrs.Alive || root.p.Anchored) { if (!pl.attrs.Alive && !root.p.Anchored && time() - (pl.takenAt ?? 0) > 3 && time() - (pl.since ?? 0) > 1 && !CHAOS && pos(root).Y < 20) errors.push(pl.name + " kiesett, de nincs a toronyban"); continue; } if (pl.round !== days) ready(pl); lagIn(pl, root); play[title](pl, dt); lagOut(pl, root); }
      else for (const pl of players) if (rootOf(pl.p.Character)) halt(pl);
      for (const npc of actors()?.kids.filter((k) => k.cls === "Model") ?? []) { const h = npc.find("Humanoid"), root = rootOf(npc); if (h.goal && !root.p.Anchored) { const y = pos(root).Y; walk(root, h.goal, h.p.WalkSpeed, dt); } }
    },
    done() { if (days < DAYS) return false; if (!closing) { closing = time() + 3; for (const pl of [...players]) { final.push([pl.p.UserId, { ...pl.attrs }, pl.since]); if (pl !== players[0]) leave(pl); } S.services.Players.ev.PlayerRemoving.fire(players[0]); } return time() > closing; },
    finish() {
      console.log(`${DAYS} nap, ${final.length} játékos, seed ${arg("seed", 1)}, leghosszabb kör ${longest.toFixed(0)} mp`);
      for (const [t, r] of Object.entries(per)) console.log(`  ${t}: túlélte ${r.won}, elvitték ${r.lost}`); if (CHAOS) console.log(`  beszállt ${stats.late}, túl későn jött ${stats.watched}, kilépett ${stats.left}, meghalt ${stats.died}, videós link ${stats.wishes} (várakozás napokban: ${waits.join(" ")})`); if (Object.keys(unfair).length) console.log("  ügyes botot vitt el: " + JSON.stringify(unfair)); for (const [r, n] of Object.entries(reasons)) console.log(`     ${n}x ${r}`);
if (!S.NOSAVE && !process.argv.includes("--flaky")) for (const [id, a, since] of final) { if (time() - (since ?? 0) < 6) continue; const s = store["player_" + id] ?? { coins: 0, best: 0, owned: {} }; if (s.coins !== a.Coins || s.best !== a.Best || Object.keys(s.owned ?? {}).sort().join() !== a.Owned.split(",").filter(Boolean).sort().join() || (s.wear?.Head ?? "") !== a.Head || (s.wear?.Trail ?? "") !== a.Trail) errors.push(`Hibás mentés: ${id} ${JSON.stringify(s)} / ${JSON.stringify(a)}`); }
      const kinds = {}; for (const e of S.sent) { const k = e[0] === "event" ? e[5] : e[0] === "step" ? "lépés " + e[2] : e[2]; kinds[k] = (kinds[k] ?? 0) + 1; } console.log("  mérés: " + JSON.stringify(kinds)); const lost = Object.values(per).reduce((n, r) => n + r.lost, 0), won = Object.values(per).reduce((n, r) => n + r.won, 0); if ((kinds["Result - Caught"] ?? 0) !== lost || (kinds["Result - Survived"] ?? 0) !== won) errors.push(`A mérés nem egyezik: ${won}/${lost}`);
    },
  };
}
let setTimeoutPhoto = null;
