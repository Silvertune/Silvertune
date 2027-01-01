--!nonstrict
-- Mentés: pénz, csillagok, fejlesztések, és az utolsó hörcsög állapota. Csak közzétett játékban
-- működik; addig minden csak a szerver leállásáig él. Pénzből és csillagból mindig a változást írjuk
-- a tárolóba, a fejlesztések szintje pedig csak nőhet, így egy hibás betöltés semmit nem töröl.
-- (A Wrongwick mentéséből készült.)

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Save = {}
local sessions = {}
local PATIENCE = 20 -- legfeljebb ennyi másodpercig várjuk az előző szervert; egy háromszor ismételt mentés ennyibe belefér
local KEEP = 24 * 60 * 60 -- ennyi másodpercig marad a naplóban egy korábbi belépés

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("GiantHamster_v1")
	end)
	if ok then
		store = result
	else
		warn("[Save] A mentés most nem elérhető (a játék nincs közzétéve?):", result)
	end
end

local function attempt(action)
	local ok, result = false, nil
	for try = 1, 3 do
		ok, result = pcall(action)
		if ok then
			break
		elseif try < 3 then
			task.wait(try * 2)
		end
	end
	return ok, result
end

local function number(value): number
	return if type(value) == "number" and value == value then value else 0
end

local function show(player: Player, session)
	player:SetAttribute("Coins", session.coins)
	player:SetAttribute("Stars", session.stars)
	player:SetAttribute("Bites", session.bites)
	for _, upgrade in Config.Upgrades do
		player:SetAttribute("Level_" .. upgrade.Id, session.levels[upgrade.Id] or 0)
	end
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Stars.Value = session.stars
		stats.Coins.Value = session.coins
	end
end

-- Betölti a játékost. Visszaadja az utolsó hörcsöge állapotát, ha van ilyen.
function Save.load(player: Player)
	-- savedX: amennyi már biztosan a tárolóban van; ready: ismerjük a mentést, lehet vásárolni
	local session = { coins = 0, stars = 0, bites = 0, levels = {}, savedCoins = 0, savedStars = 0, savedBites = 0, savedPet = { species = 1, food = 0 }, mine = false, leftPet = nil, baseCoins = 0, baseStars = 0, baseBites = 0, turn = 0, began = workspace:GetServerTimeNow(), id = "", pet = nil, saving = false, ready = store == nil, changed = false }
	session.id = tostring(session.began) -- a belépés neve a mentés naplójában
	sessions[player] = session
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Stars", "Coins" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player
	show(player, session)
	if not store then
		return nil
	end
	local ok, data = false, nil
	local since = nil
	while not ok do
		ok, data = attempt(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if sessions[player] ~= session or session.closing then
			return nil -- közben kilépett, vagy leáll a szerver
		elseif not ok then
			if RunService:IsStudio() then
				-- Studióban külön engedély kell a mentéshez; anélkül is lehessen próbálni.
				warn("[Save] Studióban most nincs mentés:", data)
				store = nil
				session.ready = true
				return nil
			end
			-- Addig próbáljuk, amíg sikerül: enélkül nem vásárolhatna.
			warn("[Save] Nem sikerült betölteni, újra próbáljuk:", data)
			task.wait(5)
		elseif type(data) == "table" and type(data.open) == "string" then
			-- Az előző belépése még nincs lezárva: a kilépési mentése úton van. Ha most töltenénk be, hiányozna belőle
			-- a legutóbb vett szint és a hörcsög utolsó növekedése. Ha az a szerver összeomlott, nem várunk tovább.
			since = since or os.clock()
			if os.clock() - since < PATIENCE then
				ok = false
				task.wait(1)
			end
		end
	end
	session.ready = true
	session.mark = true -- a betöltés végén jelezzük a többi szervernek, hogy a játékos itt van
	if type(data) ~= "table" then
		task.spawn(Save.write, player)
		return nil
	end
	-- Betöltés közben is szerezhetett pénzt: azt hozzáadjuk.
	session.savedCoins, session.savedStars, session.savedBites = number(data.coins), number(data.stars), number(data.bites)
	if type(data.pet) == "table" then
		session.savedPet = { species = number(data.pet.species), food = number(data.pet.food) }
	end
	session.baseCoins, session.baseStars, session.baseBites = session.savedCoins, session.savedStars, session.savedBites
	session.coins += session.savedCoins
	session.stars += session.savedStars
	session.bites += session.savedBites
	if type(data.levels) == "table" then
		for _, upgrade in Config.Upgrades do
			session.levels[upgrade.Id] = math.clamp(math.floor(number(data.levels[upgrade.Id])), 0, upgrade.Max)
		end
	end
	show(player, session)
	task.spawn(Save.write, player)
	return if type(data.pet) == "table" then { species = number(data.pet.species), food = number(data.pet.food), age = number(data.pet.age) } else nil
end

-- A szerver hörcsöge ennek a játékosnak a sajátja: a mentett hörcsögét folytatja, vagy új játékosként vele kezdődött.
function Save.own(player: Player)
	local session = sessions[player]
	if session then
		session.mine = true
	end
end

function Save.get(player: Player)
	return sessions[player]
end

function Save.level(player: Player, id: string): number
	local session = sessions[player]
	return if session then session.levels[id] or 0 else 0
end

function Save.add(player: Player, coins: number, bites: number?, stars: number?)
	local session = sessions[player]
	if session then
		session.coins += coins
		session.bites += bites or 0
		session.stars += stars or 0
		show(player, session)
	end
end

-- Megvesz egy szintet. Az eredmény: "bought", "poor", "max" vagy "loading".
function Save.buy(player: Player, upgrade): (string?, number)
	local session = sessions[player]
	if not session then
		return nil, 0
	end
	local level = session.levels[upgrade.Id] or 0
	local price = Config.price(upgrade.Id, level)
	if not session.ready then
		return "loading", 0
	elseif level >= upgrade.Max then
		return "max", 0
	elseif session.coins < price then
		return "poor", 0
	end
	session.coins -= price
	session.levels[upgrade.Id] = level + 1
	session.changed = true
	show(player, session)
	return "bought", price
end

-- pet: a szerver hörcsögének állapota, hogy legközelebb egyedül is innen folytathassa.
function Save.write(player: Player, pet)
	local session = sessions[player]
	if not store or not session then
		return
	end
	-- Betöltés előtt csak kilépéskor és leálláskor jutunk ide. Ilyenkor a betöltés már nem írhat a számokba: különben
	-- a régi vagyont is újnak látnánk, és a következő mentés még egyszer hozzáadná.
	if not session.ready then
		session.closing = true
	end
	while session.saving do
		task.wait(0.1) -- az előző írás óta is szerezhetett pénzt, ezért megvárjuk, és újra nézzük
	end
	pet = session.leftPet or pet
	-- A gazda hörcsögét a barátai is etetik: akkor is mentjük, ha ő maga az utolsó mentés óta nem keresett semmit.
	-- Másnál nem: a tétlen látogató mentésében a saját hörcsöge marad.
	local last = session.savedPet
	local grown = session.ready and session.mine and pet and (pet.species > last.species or pet.species == last.species and pet.food > last.food)
	local leaving = session.leaving
	local marks = session.mark and (leaving or not session.marked) -- nyitás vagy lezárás jelzése
	local quiet = false
	if session.coins == session.savedCoins and session.stars == session.savedStars and session.bites == session.savedBites and not session.changed and not grown then
		if not marks then
			return
		end
		quiet = true
		pet = nil -- csak a nyitást vagy a lezárást jelezzük: a tétlen látogató mentett hörcsöge nem változhat
	end
	session.saving = true
	session.changed = false
	local levels = table.clone(session.levels)
	local coins, stars, bites = session.coins, session.stars, session.bites
	-- A Roblox jelezhet hibát akkor is, ha az adatot beírta. Ezért nem a különbséget küldjük, hanem azt, hogy ez a belépés
	-- eddig összesen mennyit hozott, és a mentés naplója (book) megjegyzi, ebből mennyi van már benne. Így egy írás
	-- akárhányszor ismételhető, a jutalom és a vásárlás is egyszer számít.
	session.turn += 1
	local turn, now = session.turn, workspace:GetServerTimeNow()
	local gained, shone, chewed = coins - session.baseCoins, stars - session.baseStars, bites - session.baseBites
	local ok, problem = attempt(function()
		store:UpdateAsync("player_" .. player.UserId, function(old)
			local data = if type(old) == "table" then old else {}
			local book = if type(data.book) == "table" then data.book else {}
			local done = if type(book[session.id]) == "table" then book[session.id] else {}
			if number(done.turn) >= turn then
				return nil -- ez az írás, vagy egy nála újabb, már bent van
			end
			-- Csak a hiányzó részt adjuk hozzá, így egy elmaradt betöltés sem törli a régi haladást.
			data.coins = math.max(0, number(data.coins) + gained - number(done.coins))
			data.stars = number(data.stars) + shone - number(done.stars)
			data.bites = number(data.bites) + chewed - number(done.bites)
			for id, entry in book do
				if type(entry) ~= "table" or now - number(entry.at) > KEEP then
					book[id] = nil
				end
			end
			book[session.id] = { turn = turn, at = now, coins = gained, stars = shone, bites = chewed }
			data.book = book
			if leaving then
				data.open = if data.open == session.id then nil else data.open
			elseif session.ready and number(data.openAt) <= session.began then
				data.open, data.openAt = session.id, session.began
			end
			data.levels = if type(data.levels) == "table" then data.levels else {}
			for id, level in levels do
				data.levels[id] = math.max(number(data.levels[id]), level)
			end
			-- Egy régebbi belépés késve érkező írása nem cserélheti vissza az újabb hörcsögöt.
			if session.ready and pet and number(data.petAt) <= session.began then
				data.pet, data.petAt = pet, session.began
			end
			return data
		end)
	end)
	if ok then
		session.savedCoins, session.savedStars, session.savedBites = coins, stars, bites
		session.marked = true
		if leaving then
			session.mark = false
		end
		if session.ready and pet then
			session.savedPet = { species = pet.species, food = pet.food }
		end
	else
		session.changed = session.changed or not quiet
		warn("[Save] Nem sikerült menteni:", problem)
	end
	session.saving = false
end

-- currentPet: függvény, ami a hörcsög mostani állapotát adja
function Save.start(currentPet)
	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		if session then
			session.leaving = true
		end
		if session and session.mine then
			session.leftPet = currentPet() -- ami a távozása után nő, az már nem az övé
		end
		Save.write(player, currentPet())
		sessions[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			for player, session in table.clone(sessions) do
				if session.ready then -- akinek még töltődik a mentése, az a következő körben kerül sorra
					task.spawn(Save.write, player, currentPet())
				end
			end
		end
	end)
	game:BindToClose(function()
		local waiting = 0
		for player in sessions do
			waiting += 1
			sessions[player].leaving = true
			task.spawn(function()
				Save.write(player, currentPet())
				waiting -= 1
			end)
		end
		local deadline = os.clock() + 20
		while waiting > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
end

return Save
