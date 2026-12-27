--!nonstrict
-- Kis küldetések: mindig egy van, teljesítés után jön a következő. A szövegét a "Quest" attribútum viszi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Quests = {}

local function pick(list)
	return list[math.random(#list)]
end

local function show(person)
	local quest = person.quest
	person.player:SetAttribute("Quest", if quest then "🎯 " .. quest.text .. "  " .. quest.done .. "/" .. quest.need .. "   +" .. quest.coins .. " 💰" else "")
end

-- kind: milyen esemény számít bele; what: csak ez a családtag vagy rosszaság (nil: bármelyik)
local function options(person)
	-- Éjjel csak éjszakai küldetés jöhet, nappal csak nappali, hogy mindig azonnal lehessen csinálni.
	if workspace:GetAttribute("Phase") == "Night" then
		return {
			{ kind = "catch", need = 3, text = "Catch night sneakers", worth = 1 },
			{ kind = "catch", need = 5, text = "Clear the whole night", worth = 1.4 },
			{ kind = "lamp", need = 1, text = "Catch a fake lamp", worth = 1.1 },
		}
	end
	local list = {
		{ kind = "ground", need = 2, text = "Ground anyone", worth = 1.4 },
		{ kind = "combo", need = 3, text = "Right answers in a row", worth = 1 },
	}
	for _, member in person.home.members do
		table.insert(list, { kind = "ground", what = member.spec.Kind, need = 1, text = "Ground " .. member.spec.Name, worth = 1.2 })
	end
	local here = {}
	for _, member in person.home.members do
		here[member.spec.Kind] = true
	end
	for _ = 1, 3 do
		local deed = pick(Config.Deeds)
		if not deed.Who or here[deed.Who] then
			table.insert(list, { kind = "good", what = deed.Id, need = 1, text = deed.Quest, worth = 1.3 })
		end
	end
	return list
end

function Quests.new(person)
	if not person.home or #person.home.members == 0 then
		return -- még nem költözött be a családja
	end
	local choice = pick(options(person))
	while choice.text == person.lastQuest do
		choice = pick(options(person))
	end
	person.lastQuest = choice.text
	person.quest = choice
	choice.done = 0
	-- Amit a küldetés kér, azt a család szívesebben csinálja, hogy ne kelljen sokat várni rá.
	person.home.wanted = if choice.kind == "good" then choice.what else nil
	choice.coins = math.floor(Config.QuestCoins * choice.worth * math.min(2, 1 + Config.QuestGrowth * person.questsDone))
	show(person)
end

-- Történt valami; igazat ad, ha ezzel teljesült a küldetés.
function Quests.event(person, kind: string, what: string?): boolean
	local quest = person.quest
	if not quest or quest.kind ~= kind or quest.what and quest.what ~= what then
		return false
	end
	quest.done += 1
	show(person)
	return quest.done >= quest.need
end

-- A sorozat megszakadt, a combo küldetés elölről indul.
function Quests.breakCombo(person)
	if person.quest and person.quest.kind == "combo" then
		person.quest.done = 0
		show(person)
	end
end

return Quests
