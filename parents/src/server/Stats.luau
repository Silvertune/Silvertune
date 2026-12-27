--!nonstrict
-- Mérés a Roblox saját statisztikájába (Creator Dashboard > a játék > Analytics):
--   Funnel  - meddig jutnak el az új játékosok
--   Explore - "Day": hány csillaggal zárják a napot; az Economy a pénz útját mutatja
-- Csak közzétett játékban küld adatot. Személyes adatot nem küld.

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
Stats.Steps = { "Joined", "First good choice", "First grounded", "First day over", "First upgrade", "Third day over" }

function Stats.step(player: Player, step: number)
	send(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, Stats.Steps[step])
	end)
end

function Stats.day(player: Player, stars: number, nth: number)
	send(function()
		AnalyticsService:LogCustomEvent(player, "Day", stars, {
			[FIELD.CustomField01.Name] = "Day - " .. (if nth <= 3 then tostring(nth) else "4+"),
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
