-- Több szerver, egy közös, hibázó tároló: a valódi Save.luau fut, igazi Luau-ban, virtuális idővel. A hosts.mjs indítja.
-- HOSTS_SAVE(game, task, Instance, require, os, warn, workspace) a vizsgált Save.luau forrása függvényként; CASE, SEED: melyik eset.
local BAG = { { Id = "bag", Price = 8, Rise = 1.75, Max = 15 }, { Id = "speed", Price = 15, Rise = 2.15, Max = 10 }, { Id = "sauce", Price = 25, Rise = 1.85, Max = 30 } }
local function price(id, level)
	for _, u in BAG do
		if u.Id == id then
			local p = u.Price * u.Rise ^ level
			return if p < 100 then math.floor(p + 0.5) else math.floor(p / 10 + 0.5) * 10
		end
	end
	return 0
end
local function copy(v)
	if type(v) ~= "table" then return v end
	local c = {}
	for k, x in v do c[k] = copy(x) end
	return c
end

return function(SAVE, CASE, SEED, OLD)
	local state = SEED * 7919 + 17
	local function rand() -- saját véletlen: minden változat ugyanazt kapja
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
	for _ = 1, 10 do rand() end
	local function u(a, b) return a + rand() * (b - a) end

	-- ütemező
	local now, queue, order, errors = 0, {}, 0, {}
	local function at(t, f)
		order += 1
		table.insert(queue, { t = t, n = order, f = f })
	end
	local function resume(co, ...)
		local ok, e = coroutine.resume(co, ...)
		if not ok then table.insert(errors, tostring(e)) end
	end
	local function spawn(f, ...)
		local co = coroutine.create(f)
		resume(co, ...)
		return co
	end
	local function wait(s)
		local co = coroutine.running()
		at(now + math.max(s or 0, 0.03), function() resume(co) end)
		coroutine.yield()
		return s
	end

	-- közös tároló
	local db, versions = nil, {}
	local C = { before = 0, ghost = 0, late = 0, put = { 0.1, 1 }, get = { 0.1, 0.6 }, lag = { 1, 15 } }
	local stat = { writes = 0, before = 0, ghost = 0, late = 0, sessions = 0, slowest = 0, switches = 0, buys = 0, again = 0 }
	local fails, force = 0, {} -- force: a soron következő írások előírt sorsa
	local function commit(f, why)
		local old = copy(db)
		local new = f(old)
		if new ~= nil then
			db = copy(new)
			table.insert(versions, { t = now, v = copy(db), why = why })
			stat.writes += 1
		else
			stat.again += 1
		end
		return copy(new)
	end

	local function host(name, code)
		local removing, closers, cache = {}, {}, nil
		local H = { name = name, pet = { species = 1, food = 0, age = 0 }, here = nil, closed = false }
		local store = {
			GetAsync = function()
				if cache and now - cache.t < 4 then return copy(cache.v) end
				wait(u(C.get[1], C.get[2]))
				local v = copy(db)
				cache = { t = now, v = copy(v) }
				wait(u(C.get[1], C.get[2]))
				return v
			end,
			UpdateAsync = function(_, _, f)
				local d, fate = u(C.put[1], C.put[2]), table.remove(force, 1)
				if not fate then
					local r = rand()
					fate = if r < C.before then "before" elseif r < C.before + C.ghost then "ghost" elseif r < C.before + C.ghost + C.late then "late" else "ok"
				end
				if fate == "before" then -- egymás után legfeljebb kétszer vész el valóban, így a harmadik próbálkozás mindig számít
					fails += 1
					if fails > 2 then fate = "ok" end
				end
				if fate ~= "before" then fails = 0 end
				wait(d * 0.6)
				if fate == "before" then
					stat.before += 1
					error("502: nem írta be")
				elseif fate == "late" then
					stat.late += 1
					at(now + u(C.lag[1], C.lag[2]), function() commit(f, name .. " késve") end)
					wait(d * 0.4)
					error("timeout: később írja be")
				end
				local v = commit(f, name)
				cache = { t = now, v = copy(db) }
				wait(d * 0.4)
				if fate == "ghost" then
					stat.ghost += 1
					error("timeout: pedig beírta")
				end
				return v
			end,
		}
		local service = {
			DataStoreService = { GetDataStore = function() return store end },
			Players = { PlayerRemoving = { Connect = function(_, f) table.insert(removing, f) end } },
			ReplicatedStorage = { WaitForChild = function(s) return s end },
			RunService = { IsStudio = function() return false end },
		}
		local game = { GetService = function(_, n) return service[n] end, BindToClose = function(_, f) table.insert(closers, f) end, JobId = name }
		local instance = { new = function(class) return { Class = class } end }
		local clock = { clock = function() return now + 1000 end, time = function() return math.floor(1800000000 + now) end }
		local function hostWait(s) -- összeomlott szerveren semmi nem fut tovább
			wait(s)
			if H.dead then coroutine.yield() end
			return s
		end
		H.Save = (code or SAVE)(game, { wait = hostWait, spawn = spawn }, instance, function() return { Upgrades = BAG, price = price } end, clock, function() end, { GetServerTimeNow = function() return 1800000000 + now end })
		H.Save.start(function() return copy(H.pet) end)
		function H.remove(p) for _, f in removing do spawn(f, p) end end
		function H.close() if not H.closed then H.closed = true for _, f in closers do spawn(f) end end end
		return H
	end

	-- számláló: a játéktól függetlenül, csak a saját bevételéből, kiadásából és a saját árlistájából
	local L = { coins = 100000, stars = 3, bites = 5000, levels = { bag = 4, speed = 3, sauce = 2 }, pet = { species = 3, food = 9000, age = 5 } }
	db = copy(L)
	local bad, kinds = {}, {}
	local function fail(kind, text)
		if not kinds[kind] then kinds[kind] = true table.insert(bad, kind .. ": " .. text) end
	end
	local function spend(H, p, id)
		local s = H.Save.get(p)
		local before = s and s.levels[id] or 0
		local item
		for _, one in BAG do
			if one.Id == id then item = one end
		end
		if H.Save.buy(p, item) == "bought" then
			stat.buys += 1
			L.coins -= price(id, before)
			if before < L.levels[id] then fail("kétszer fizetett szint", `{id}: a {before + 1}. szintet újra kifizette, pedig a {L.levels[id]}. már megvolt`) end
			L.levels[id] = math.max(L.levels[id], before + 1)
		end
	end
	-- egy belépés: H szerveren, hossz mp-ig; a kilépés végén visszatér
	local function session(H, long, how)
		stat.sessions += 1
		local p = { UserId = 1, name = "p", SetAttribute = function() end, FindFirstChild = function(s) return s.stats end }
		p.stats = { Stars = {}, Coins = {} }
		local here, ready, t0 = true, false, now
		spawn(function()
			local pet = H.Save.load(p)
			if not here then return end
			ready = true
			stat.slowest = math.max(stat.slowest, math.ceil(now - t0))
			local s = H.Save.get(p)
			if pet and L.pet and (pet.species < L.pet.species or pet.species == L.pet.species and pet.food < L.pet.food - 1e-6) then
				fail("régi hörcsöget töltött be", string.format("%s: %d/%.0f, kilépéskor %d/%.0f volt", H.name, pet.species, pet.food, L.pet.species, L.pet.food))
			end
			if how.visitor then
				H.pet = { species = 6, food = 400, age = 1 }
			else
				if pet then H.pet = copy(pet) end
				if H.Save.own then H.Save.own(p) end
			end
			if how.idle then return end
			while here do
				wait(u(0.5, 2))
				if here then
					local c, b = math.floor(u(5, 60)), math.floor(u(1, 4))
					H.Save.add(p, c, b) L.coins += c L.bites += b
					H.pet.food += u(5, 20)
					if rand() < 0.01 then H.Save.add(p, 0, 0, 1) L.stars += 1 end
					if rand() < 0.1 then spend(H, p, BAG[math.floor(u(1, 3.999))].Id) end
				end
			end
		end)
		if how.early then
			while not ready and now - t0 < 4 do
				wait(0.3)
				if not ready then H.Save.add(p, 7, 2) L.coins += 7 L.bites += 2 end
			end
		end
		wait(long)
		if how.crash then -- összeomlás: nincs kilépési mentés, ami nem volt még a tárolóban, az elvész
			here = false
			H.dead = true
			wait(8)
			L = copy(db)
			return
		end
		if how.lastBuy and ready then spend(H, p, "sauce") end
		here = false
		if ready and not how.visitor then L.pet = copy(H.pet) end
		for _, f in how.fate or {} do table.insert(force, f) end
		if how.visitor then -- látogató: a szerveren másé a hörcsög, a sajátja nem változhat
			H.pet = { species = 6, food = 500, age = 1 }
		end
		if how.close then H.close() wait(u(0.05, 1.5)) end
		H.remove(p)
	end

	local A, B, D = host("A"), host(if CASE == "T12" then "régi" else "B", if CASE == "T12" then OLD else nil), host("C")
	local finished = false
	spawn(function()
		if CASE == "T0" then session(A, u(60, 300), {}) wait(30) session(B, u(60, 300), {})
		elseif CASE == "T1" then at(119, function() force = { "ghost" } end) session(A, u(140, 220), {})
		elseif CASE == "T2" then at(119, function() force = { "ghost", "ghost", "ghost" } end) session(A, u(140, 220), {})
		elseif CASE == "T3" then session(A, u(30, 110), { fate = { "ghost" } })
		elseif CASE == "T4" then C.put = { 0.5, 4 } session(A, u(30, 110), { fate = { if rand() < 0.5 then "ghost" else "before", "ghost" }, lastBuy = true }) wait(u(0.1, 5)) session(A, u(30, 90), {})
		elseif CASE == "T5" then C.put = { 0.5, 4 } session(A, u(30, 110), { fate = { "ghost", "ghost" }, lastBuy = true }) wait(u(1, 6)) stat.switches += 1 session(B, u(5, 90), {})
		elseif CASE == "T6" then session(A, u(30, 110), { fate = { "late" }, lastBuy = true }) wait(u(1, 10)) stat.switches += 1 session(B, u(5, 90), {})
		elseif CASE == "T7" then session(A, u(30, 110), { fate = { "ghost" }, close = true, lastBuy = true }) wait(u(3, 10)) stat.switches += 1 session(B, u(20, 90), {})
		elseif CASE == "T8" then C.put = { 3, 9 } session(A, u(30, 110), { lastBuy = true }) wait(u(0.5, 4)) stat.switches += 1 session(B, u(20, 90), {})
		elseif CASE == "T10" then session(A, u(130, 200), { crash = true }) stat.switches += 1 session(B, u(40, 90), {})
		elseif CASE == "T11" then C.lag = { 14, 30 } session(A, u(30, 110), { fate = { "late", "late", "late" }, lastBuy = true }) wait(u(0.5, 3)) stat.switches += 1 session(B, u(40, 90), {})
		elseif CASE == "T12" then session(A, u(60, 200), {}) wait(20) session(B, u(60, 200), {}) wait(20) session(D, u(60, 200), {})
		elseif CASE == "T13" then C.ghost = 0.3 session(A, u(5, 300), { visitor = true, idle = true }) wait(u(1, 10)) stat.switches += 1 session(B, u(5, 300), { visitor = true, idle = true, close = rand() < 0.5 })
		elseif CASE == "T14" then wait(118.2) C.get, C.put = { 1, 1.6 }, { 5, 8 } session(A, u(20, 90), { early = true })
		else -- T9: fél óra, három szerver, vegyes hibák
			C.before, C.ghost, C.late, C.put, C.lag = 0.1, 0.12, 0.04, { 0.1, 3 }, { 1, 8 }
			local last = A
			while now < 1800 do
				session(last, u(20, 260), { lastBuy = rand() < 0.3, idle = rand() < 0.1 })
				wait(if rand() < 0.5 then u(1, 8) else u(20, 60))
				local nextHost = ({ A, B, D })[math.floor(u(1, 3.999))]
				if nextHost ~= last then stat.switches += 1 end
				last = nextHost
			end
			C.before, C.ghost, C.late = 0, 0, 0
		end
		finished = now
	end)
	while #queue > 0 and now < 2600 and not (finished and now > finished + 60) do
		local best = 1
		for i = 2, #queue do
			local q, b = queue[i], queue[best]
			if q.t < b.t or q.t == b.t and q.n < b.n then best = i end
		end
		local q = table.remove(queue, best)
		now = math.max(now, q.t)
		q.f()
	end
	for _, k in { "coins", "stars", "bites" } do
		if db[k] ~= L[k] then fail(if db[k] > L[k] then `dupla {k}` else `hiányzó {k}`, `tárolóban {db[k]}, helyes {L[k]}`) end
	end
	for id, n in L.levels do
		if db.levels[id] ~= n then fail("fejlesztés eltér", `{id}: {db.levels[id]}, helyes {n}`) end
	end
	if db.pet.species ~= L.pet.species or math.abs(db.pet.food - L.pet.food) > 1e-6 then fail("a mentett hörcsög régi", string.format("%d/%.1f, helyes %d/%.1f", db.pet.species, db.pet.food, L.pet.species, L.pet.food)) end
	local size = 0
	for _ in db.book or {} do size += 1 end
	return { bad = bad, stat = stat, errors = errors, book = size, versions = #versions, L = L, db = db, history = versions }
end
