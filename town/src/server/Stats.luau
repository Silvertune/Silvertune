--!nonstrict
-- Mérés a Roblox saját statisztikájába (Creator Dashboard > a játék > Analytics):
--   Funnel  - meddig jutnak el az új játékosok
--   Explore - "Day": melyik szabály hogyan ér véget (Survived, Caught, Quit), az érték a benne töltött idő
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
Stats.Steps = { "Joined", "Playing", "First day over", "Second day", "Third day over", "Fifth day" }

function Stats.step(player: Player, step: number)
	send(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, Stats.Steps[step])
	end)
end

-- result: "Survived", "Caught" vagy "Quit"; nth: hányadik napja ez a játékosnak ezen a szerveren
function Stats.day(player: Player, rule: string, result: string, seconds: number, nth: number)
	send(function()
		AnalyticsService:LogCustomEvent(player, "Day", math.floor(seconds), {
			[FIELD.CustomField01.Name] = "Rule - " .. rule,
			[FIELD.CustomField02.Name] = "Result - " .. result,
			[FIELD.CustomField03.Name] = "Day - " .. (if nth <= 3 then tostring(nth) else "4+"),
		})
	end)
end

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
