--!nonstrict
-- Mentés: pénz, csillagok, napok, fejlesztések. Csak közzétett játékban működik; addig minden
-- csak a szerver leállásáig él. Számokból a változást írjuk a tárolóba, a fejlesztésekből pedig
-- mindig a nagyobb szintet tartjuk meg, így egy hibás betöltés semmit nem töröl.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Upgrades = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Upgrades"))

local Save = {}
local sessions = {}
local COUNTS = { "coins", "stars", "days" }
local LABELS = { coins = "Coins", stars = "Stars", days = "Days" }

-- Hányadik nap van (világidő szerint); a napi ajándékhoz
local function today(): number
	return math.floor(os.time() / 86400)
end

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("GroundYourParents_v1")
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
	return if type(value) == "number" then value else 0
end

local function show(player: Player, session)
	local stats = player:FindFirstChild("leaderstats")
	for _, key in COUNTS do
		player:SetAttribute(LABELS[key], session[key])
		local value = stats and stats:FindFirstChild(LABELS[key])
		if value then
			value.Value = session[key]
		end
	end
	for _, item in Upgrades do
		player:SetAttribute("Up_" .. item.Id, session.levels[item.Id] or 0)
	end
end

-- loaded: meghívjuk, ha megjött a régi mentés
function Save.load(player: Player, loaded)
	-- saved: ami már biztosan a tárolóban van; ready: lehet vásárolni, mert ismerjük a mentést
	local session = { coins = 0, stars = 0, days = 0, saved = { coins = 0, stars = 0, days = 0 }, levels = {}, gift = { day = 0, streak = 0 }, saving = false, ready = store == nil, changed = false }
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
	while store and not session.ready do
		local ok, data = attempt(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if sessions[player] ~= session then
			return
		elseif ok then
			session.ready = true
			if type(data) == "table" then
				-- Betöltés közben is szerezhetett pénzt: azt hozzáadjuk.
				for _, key in COUNTS do
					session[key] += number(data[key])
					session.saved[key] = number(data[key])
				end
				if type(data.levels) == "table" then
					for _, item in Upgrades do
						session.levels[item.Id] = math.min(number(data.levels[item.Id]), #item.Prices)
					end
				end
				if type(data.gift) == "table" then
					session.gift = { day = number(data.gift.day), streak = number(data.gift.streak) }
				end
				show(player, session)
			end
		else
			warn("[Save] Nem sikerült betölteni, később újra próbáljuk:", data)
			task.wait(15)
			if sessions[player] ~= session then
				return
			end
		end
	end
	loaded()
end

function Save.add(player: Player, coins: number, stars: number, days: number)
	local session = sessions[player]
	if session then
		session.coins += coins
		session.stars += stars
		session.days += days
		show(player, session)
	end
end

function Save.get(player: Player, key: string): number
	local session = sessions[player]
	return if session then session[key] else 0
end

function Save.level(player: Player, id: string): number
	local session = sessions[player]
	return if session then session.levels[id] or 0 else 0
end

-- Napi ajándék: ha ma még nem kapott, visszaadja, hányadik egymás utáni napja ez.
function Save.claimGift(player: Player): number?
	local session = sessions[player]
	if not session or not session.ready or session.gift.day >= today() then
		return nil
	end
	local streak = if session.gift.day == today() - 1 then session.gift.streak + 1 else 1
	session.gift = { day = today(), streak = streak }
	session.changed = true
	return streak
end

-- Az eredmény: "bought", "poor", "max" vagy "loading"; a második érték az ár
function Save.buy(player: Player, item): (string?, number)
	local session = sessions[player]
	if not session then
		return nil, 0
	elseif not session.ready then
		return "loading", 0
	end
	local level = session.levels[item.Id] or 0
	local price = item.Prices[level + 1]
	if not price then
		return "max", 0
	elseif session.coins < price then
		return "poor", price
	end
	session.coins -= price
	session.levels[item.Id] = level + 1
	session.changed = true
	show(player, session)
	return "bought", price
end

function Save.write(player: Player)
	local session = sessions[player]
	if not store or not session then
		return
	end
	while session.saving do
		task.wait(0.1) -- az előző írás óta is szerezhetett pénzt, ezért megvárjuk, és újra nézzük
	end
	local gained, now, any = {}, {}, session.changed
	for _, key in COUNTS do
		now[key] = session[key]
		gained[key] = session[key] - session.saved[key]
		any = any or gained[key] ~= 0
	end
	if not any then
		return
	end
	session.saving = true
	session.changed = false
	local levels, gift = table.clone(session.levels), table.clone(session.gift)
	local ok, problem = attempt(function()
		store:UpdateAsync("player_" .. player.UserId, function(old)
			local data = if type(old) == "table" then old else {}
			for _, key in COUNTS do
				data[key] = math.max(0, number(data[key]) + gained[key])
			end
			data.levels = if type(data.levels) == "table" then data.levels else {}
			for id, level in levels do
				data.levels[id] = math.max(number(data.levels[id]), level)
			end
			if type(data.gift) ~= "table" or number(data.gift.day) < gift.day then
				data.gift = gift
			end
			return data
		end)
	end)
	if ok then
		session.saved = now
	else
		session.changed = true
		warn("[Save] Nem sikerült menteni:", problem)
	end
	session.saving = false
end

function Save.start()
	Players.PlayerRemoving:Connect(function(player)
		Save.write(player)
		sessions[player] = nil
	end)
	game:BindToClose(function()
		local waiting = 0
		for player in sessions do
			waiting += 1
			task.spawn(function()
				Save.write(player)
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
