--!nonstrict
-- Mentés: pénz, a leghosszabb túlélési sorozat, a megvett és a viselt tárgyak. Csak közzétett
-- játékban működik; addig minden csak a szerver leállásáig él. Pénzből mindig a változást írjuk
-- a tárolóba, a megvett tárgyakhoz pedig csak hozzáadunk, így egy hibás betöltés semmit nem töröl.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))

local Save = {}
local sessions = {}

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("Wrongwick_v1")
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

local function show(player: Player, session)
	player:SetAttribute("Coins", session.coins)
	player:SetAttribute("Best", session.best)
	local owned = {}
	for _, item in Items do
		if session.owned[item.Id] then
			table.insert(owned, item.Id)
		end
	end
	player:SetAttribute("Owned", table.concat(owned, ","))
	for _, slot in { "Head", "Trail" } do
		player:SetAttribute(slot, session.wear[slot] or "")
	end
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Coins.Value = session.coins
		stats.Best.Value = session.best
	end
end

function Save.load(player: Player)
	-- saved: amennyi pénz már biztosan a tárolóban van; ready: lehet vásárolni, mert ismerjük a mentést;
	-- changed: van mentetlen vásárlás vagy átöltözés
	local session = { coins = 0, best = 0, saved = 0, savedBest = 0, saving = false, owned = {}, wear = {}, ready = store == nil, changed = false }
	sessions[player] = session
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, name in { "Best", "Coins" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = stats
	end
	stats.Parent = player
	show(player, session)
	if store then
		local ok, data = attempt(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if not ok then
			warn("[Save] Nem sikerült betölteni:", data)
			return
		elseif sessions[player] ~= session then
			return
		end
		session.ready = true
		if type(data) == "table" then
			-- Betöltés közben is szerezhetett pénzt: azt hozzáadjuk.
			local coins = if type(data.coins) == "number" then data.coins else 0
			local best = if type(data.best) == "number" then data.best else 0
			session.coins += coins
			session.saved = coins
			session.best = math.max(session.best, best)
			session.savedBest = best
			if type(data.owned) == "table" then
				for id in data.owned do
					session.owned[id] = true
				end
			end
			if type(data.wear) == "table" then
				for _, slot in { "Head", "Trail" } do
					local id = data.wear[slot]
					session.wear[slot] = if type(id) == "string" and session.owned[id] then id else nil
				end
			end
			show(player, session)
		end
	end
end

function Save.add(player: Player, coins: number, streak: number?)
	local session = sessions[player]
	if session then
		session.coins += coins
		session.best = math.max(session.best, streak or 0)
		show(player, session)
	end
end

-- Megveszi a tárgyat, vagy ha már megvan, felveszi, illetve leveszi.
-- Az eredmény: "bought", "worn", "off", "poor" (kevés a pénz) vagy "loading" (a mentés nincs betöltve).
function Save.pick(player: Player, item): string?
	local session = sessions[player]
	if not session then
		return nil
	end
	local result = "worn"
	if not session.owned[item.Id] then
		if not session.ready then
			return "loading"
		elseif session.coins < item.Price then
			return "poor"
		end
		session.coins -= item.Price
		session.owned[item.Id] = true
		result = "bought"
	elseif session.wear[item.Slot] == item.Id then
		result = "off"
	end
	session.wear[item.Slot] = if result == "off" then nil else item.Id
	session.changed = true
	show(player, session)
	return result
end

function Save.coins(player: Player): number
	local session = sessions[player]
	return if session then session.coins else 0
end

function Save.write(player: Player)
	local session = sessions[player]
	if not store or not session then
		return
	end
	while session.saving do
		task.wait(0.1) -- az előző írás óta is szerezhetett pénzt, ezért megvárjuk, és újra nézzük
	end
	if session.coins == session.saved and session.best == session.savedBest and not session.changed then
		return
	end
	session.saving = true
	session.changed = false
	local owned, wear = table.clone(session.owned), table.clone(session.wear)
	local coins, best = session.coins, session.best
	local gained = coins - session.saved
	local ok, problem = attempt(function()
		store:UpdateAsync("player_" .. player.UserId, function(old)
			local data = if type(old) == "table" then old else {}
			-- A különbséget adjuk hozzá, így egy elmaradt betöltés sem törli a régi pénzt.
			data.coins = math.max(0, (if type(data.coins) == "number" then data.coins else 0) + gained)
			data.best = math.max(if type(data.best) == "number" then data.best else 0, best)
			data.owned = if type(data.owned) == "table" then data.owned else {}
			for id in owned do
				data.owned[id] = true
			end
			if session.ready then
				data.wear = wear
			end
			return data
		end)
	end)
	if ok then
		session.saved = coins
		session.savedBest = best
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
