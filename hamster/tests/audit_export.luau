-- CSAK OLVAS. Egy mentés előző változatait írja ki az Output ablakba, az audit.py bemenetének formájában.
-- Studio > View > Command Bar, a közzétett játék megnyitva, és a Studio API-hozzáférése bekapcsolva.
-- Írd be a saját tesztfiókod azonosítóját. A Roblox a felülírt változatokat 30 napig őrzi.
-- Még NEM futott valódi Robloxban. Nincs benne SetAsync, UpdateAsync, IncrementAsync vagy RemoveAsync, és ne is legyen.
local USERS = { 0 }

local HttpService = game:GetService("HttpService")
local store = game:GetService("DataStoreService"):GetDataStore("GiantHamster_v1")
for _, id in USERS do
	local key, versions = "player_" .. id, {}
	local pages = store:ListVersionsAsync(key, Enum.SortDirection.Ascending)
	while true do
		for _, item in pages:GetCurrentPage() do
			if not item.IsDeleted then
				local value = store:GetVersionAsync(key, item.Version)
				if type(value) == "table" then
					table.insert(versions, { time = item.CreatedTime / 1000, coins = value.coins, stars = value.stars, bites = value.bites, pet = value.pet, levels = value.levels })
				end
				task.wait(0.5) -- lassan, hogy a játék mentéseinek is maradjon keret
			end
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
	print(HttpService:JSONEncode({ key = key, versions = versions }))
end
