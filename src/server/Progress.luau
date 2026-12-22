--!nonstrict
-- Mentés: melyik fejezetig jutott el a játékos, és melyik befejezéseket látta.
--
-- A haladás csak nőhet: íráskor mindig összefésüljük azzal, ami már el van mentve,
-- így egy hibás betöltés vagy egy másik szerver sem tudja visszaállítani.
-- Közzé nem tett játékban a Roblox nem enged menteni; ilyenkor a haladás
-- csak addig él, amíg a szerver fut.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local STORE_NAME = "Progress_v1"
local ATTEMPTS = 3

local Progress = {}

local sessions = {} -- játékosonként: { data, dirty, saving }
local changed = Instance.new("BindableEvent")
Progress.Changed = changed.Event -- akkor szól, ha valakinek betöltődött vagy nőtt a haladása

local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[Progress] A mentés most nem elérhető (a játék nincs közzétéve?):", result)
	end
end

local function newData()
	return { unlocked = 1, endings = {} }
end

-- A "from" haladását beleolvasztja az "into"-ba; a hibás mezőket kihagyja.
local function merge(into, from)
	if type(from) ~= "table" then
		return
	end
	if type(from.unlocked) == "number" then
		into.unlocked = math.max(into.unlocked, from.unlocked)
	end
	if type(from.endings) == "table" then
		for name, seen in from.endings do
			if seen == true then
				into.endings[name] = true
			end
		end
	end
end

local function keyOf(player: Player): string
	return "player_" .. player.UserId
end

-- Néhányszor megpróbálja, egyre hosszabb szünetekkel.
local function attempt(action)
	local ok, result = false, nil
	for try = 1, ATTEMPTS do
		ok, result = pcall(action)
		if ok then
			break
		elseif try < ATTEMPTS then
			task.wait(try * 2)
		end
	end
	return ok, result
end

local function save(player: Player)
	local session = sessions[player]
	if not store or not session or not session.dirty or session.saving then
		return
	end
	session.saving = true
	while session.dirty do
		session.dirty = false -- ha mentés közben változik, a ciklus újra ment
		local ok, problem = attempt(function()
			store:UpdateAsync(keyOf(player), function(old)
				local merged = newData()
				merge(merged, old)
				merge(merged, session.data)
				return merged
			end)
		end)
		if not ok then
			session.dirty = true -- percenként és kilépéskor újra megpróbáljuk
			warn("[Progress] Nem sikerült menteni:", problem)
			break
		end
	end
	session.saving = false
end

local function load(player: Player)
	if sessions[player] then
		return
	end
	local session = { data = newData(), dirty = false, saving = false }
	sessions[player] = session
	if store then
		local ok, result = attempt(function()
			return store:GetAsync(keyOf(player))
		end)
		if ok then
			merge(session.data, result)
		else
			warn("[Progress] Nem sikerült betölteni:", result)
		end
	end
	changed:Fire()
end

function Progress.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		save(player)
		-- Ha épp fut egy mentés, azt még megvárjuk.
		while sessions[player] and sessions[player].saving do
			task.wait(0.1)
		end
		sessions[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(60)
			for player in sessions do
				task.spawn(save, player) -- csak akkor ír, ha van mentetlen haladás
			end
		end
	end)
	-- Leálláskor a szerver legfeljebb 25 másodpercet vár a függő mentésekre.
	game:BindToClose(function()
		local deadline = os.clock() + 25
		for player in sessions do
			task.spawn(save, player)
		end
		local pending = true
		while pending and os.clock() < deadline do
			pending = false
			for _, session in sessions do
				pending = pending or session.saving
			end
			task.wait(0.1)
		end
	end)
end

-- A legtovább jutott jelenlévő játékos haladása: a barátai vele tarthatnak.
function Progress.groupUnlocked(): number
	local unlocked = 1
	for _, session in sessions do
		unlocked = math.max(unlocked, session.data.unlocked)
	end
	return unlocked
end

function Progress.endingsSeen(player: Player): number
	local count = 0
	local session = sessions[player]
	if session then
		for _ in session.data.endings do
			count += 1
		end
	end
	return count
end

-- Mindenkinek jóváírja, aki a fejezet végén jelen van, és rögtön menti.
function Progress.complete(chapter: number, ending: string?)
	for _, player in Players:GetPlayers() do
		local session = sessions[player]
		if session then
			local update = { unlocked = chapter + 1, endings = {} }
			if ending then
				update.endings[ending] = true
			end
			merge(session.data, update)
			session.dirty = true
			task.spawn(save, player)
		end
	end
	changed:Fire()
end

return Progress
