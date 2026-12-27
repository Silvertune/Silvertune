--!nonstrict
-- Mérés a Roblox saját statisztikájába (Creator Dashboard > a játék > Analytics):
--   Funnel  - meddig jutnak el az új játékosok
--   Explore - "Grew": mikor éri el a hörcsög a méreteket (az érték: a szerver kora másodpercben)
--   Economy - mennyi pénz jön be, és mire költik
-- Csak közzétett játékban küld adatot, Studióban nem csinál semmit. Személyes adatot nem küld.

local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local Stats = {}

local active = not RunService:IsStudio()
local FIELD = Enum.AnalyticsCustomFieldKeys

local function send(action)
	if active then
		local ok, problem = pcall(action)
		if not ok then
			warn("[Stats] Nem sikerült elküldeni:", problem)
		end
	end
end

-- Az első lépések; a sorrend számít, mert egy későbbi lépés a korábbiakat is teljesíti.
Stats.Steps = { "Joined", "First snack", "First feeding", "First upgrade", "Hundred bites", "First launch" }

function Stats.step(player: Player, step: number)
	send(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, Stats.Steps[step])
	end)
end

function Stats.grew(player: Player, stage: string, species: string, seconds: number)
	send(function()
		AnalyticsService:LogCustomEvent(player, "Grew", math.floor(seconds), {
			[FIELD.CustomField01.Name] = "Size - " .. stage,
			[FIELD.CustomField02.Name] = "Hamster - " .. species,
		})
	end)
end

-- Az etetés pénzét percenként egyben küldjük, mert darabonként túl sok lenne.
function Stats.earned(player: Player, amount: number, balance: number)
	if amount > 0 then
		send(function()
			AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source, "Coins", amount, balance, Enum.AnalyticsEconomyTransactionType.Gameplay.Name)
		end)
	end
end

function Stats.spent(player: Player, item: string, amount: number, balance: number)
	send(function()
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Sink, "Coins", amount, balance, Enum.AnalyticsEconomyTransactionType.Shop.Name, item)
	end)
end

return Stats
