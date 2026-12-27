--!nonstrict
-- Ground Your Parents! Minden játékosnak saját háza és rosszalkodó családja van.
-- A nap az egész utcában egyszerre telik: Day (nevelés), Dusk (lefekvés), Night (szökés),
-- Report (bizonyítvány). Aki menet közben jön, azonnal beszáll.
--
-- Videózáshoz (Play előtt, a parancssorban):
--   workspace:SetAttribute("FilmMode", true)  eltünteti a feliratokat és a gombokat;
--   nevelni ilyenkor is lehet a billentyűkkel (1, 2, 3)

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local Family = require(script.Parent:WaitForChild("Family"))
local Figures = require(script.Parent:WaitForChild("Figures"))
local Map = require(script.Parent:WaitForChild("Map"))
local Quests = require(script.Parent:WaitForChild("Quests"))
local Save = require(script.Parent:WaitForChild("Save"))
local Stats = require(script.Parent:WaitForChild("Stats"))

local TICK = 0.1

local event = Instance.new("RemoteEvent")
event.Name = "HomeEvent"
event.Parent = ReplicatedStorage

local map = Map.build(workspace)
local people = {} -- játékosonként: { player, home, combo, dayStars, dayCoins, days, since, busyUntil, waved }
local phase = "Day"

local UPGRADES = {}
for _, item in Upgrades do
	UPGRADES[item.Id] = item
end

-------------------------------------------------------------------------------
-- Hangulat
-------------------------------------------------------------------------------

local rgb = Color3.fromRGB
local LOOKS = {
	Day = { 14.6, 2.7, rgb(98, 92, 112), rgb(128, 128, 146), rgb(172, 220, 255) },
	Dusk = { 17.6, 2, rgb(116, 82, 104), rgb(140, 98, 118), rgb(255, 178, 150) },
	-- Este is jól látni mindent: kék, de nem ijesztő
	Night = { 0, 1, rgb(70, 74, 128), rgb(78, 86, 152), rgb(56, 62, 130) },
	Report = { 7.6, 2.4, rgb(110, 96, 104), rgb(138, 122, 130), rgb(255, 214, 172) },
}

local function setPhase(name: string)
	phase = name
	local look = LOOKS[name]
	-- A napszakok lágyan mennek át egymásba; az óra ugrik, hogy a nap ne szaladjon végig az égen.
	Lighting.ClockTime = look[1]
	TweenService:Create(Lighting, TweenInfo.new(1.5), { Brightness = look[2], Ambient = look[3], OutdoorAmbient = look[4], FogColor = look[5] }):Play()
	Lighting.ExposureCompensation = 0
	Lighting.FogStart = 140
	Lighting.FogEnd = 420
	for _, home in map.homes do
		for _, light in home.lights do
			light.Enabled = name == "Night" or name == "Dusk"
		end
	end
	for _, light in map.lights do
		light.Enabled = name == "Night" or name == "Dusk"
	end
	workspace:SetAttribute("Phase", name)
end

local grade = Instance.new("ColorCorrectionEffect")
grade.Saturation = 0.18
grade.Contrast = 0.08
grade.TintColor = rgb(255, 250, 242)
grade.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.35
bloom.Size = 20
bloom.Threshold = 1.6
bloom.Parent = Lighting
local rays = Instance.new("SunRaysEffect")
rays.Intensity = 0.06
rays.Spread = 0.7
rays.Parent = Lighting

-------------------------------------------------------------------------------
-- Pénz, csillag
-------------------------------------------------------------------------------

local function send(player: Player, kind: string, data)
	event:FireClient(player, kind, data)
end

local function earn(home, player: Player, coins: number, stars: number, why: string, pay: number?)
	local person = people[player]
	if not person then
		return
	end
	local level = if person.home then Save.level(player, "house") else 0
	if home and os.clock() < (home.rushUntil or 0) and why ~= "report" then
		coins *= Config.RushPay
	end
	local amount = math.floor(coins * (pay or 1) * (1 + Config.HouseBonus * level) + 0.5)
	person.dayCoins += amount
	person.dayStars += stars
	Save.add(player, amount, stars, 0)
	send(player, "Pay", { coins = amount, stars = stars, why = why, combo = person.combo })
end

-- A játékos teste, ha játszható állapotban van
local function rootOf(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if root and humanoid and humanoid.Health > 0 then root else nil, humanoid
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local ctx = {
	actors = map.actors,
	earn = earn,
	phase = function(): string
		return phase
	end,
	-- Grandma cukorkát osztott
	rush = function(home)
		if home.owner then
			send(home.owner, "Toast", { text = "🍬 SUGAR RUSH! " .. Config.RushPay .. "x coins!", style = "gold" })
			send(home.owner, "Sound", "Buy")
		end
	end,
	-- A ház gazdája közel van-e: ilyenkor a lopakodó lámpának tetteti magát.
	near = function(home, position: Vector3): boolean
		local root = home.owner and rootOf(home.owner)
		return root ~= nil and flatDistance(root.Position, position) < 18
	end,
}

-------------------------------------------------------------------------------
-- Házak és családok
-------------------------------------------------------------------------------

for _, home in map.homes do
	home.members = {}
	home.owner = nil
	home.upgrade = function(id: string): number
		return if home.owner then Save.level(home.owner, id) else 0
	end
	home.sign.Text = "FOR RENT"
end

local function hasMember(home, kind: string): boolean
	for _, member in home.members do
		if member.spec.Kind == kind then
			return true
		end
	end
	return false
end

-- Beköltözteti, akinek már itt a helye. A figurák betöltése időbe telhet, ezért külön szálon megy.
local function fillHome(home)
	home.refill = true
	if home.filling then
		return
	end
	home.filling = true
	while home.refill do
		home.refill = false
		for place, spec in Config.Family do
			local owner = home.owner
			if owner and not hasMember(home, spec.Kind) and (not spec.Needs or Save.level(owner, spec.Needs) > 0) then
				local member = Family.new(ctx, home, spec, place)
				if home.owner ~= owner then
					member:destroy() -- közben elment a gazda
					home.refill = true
					break
				end
				table.insert(home.members, member)
				if phase == "Day" then
					-- Az első látvány azonnal legyen vicces: rögtön rosszalkodva érkezik.
					member:resetDay()
					if place == 1 then
						member:startDeed(Config.Deeds[1], true)
					else
						member:idle(if place == 2 then 4 else 1)
					end
				else
					member:setPhase(phase)
				end
			end
		end
	end
	home.filling = false
end

local function applyUpgrades(person)
	local player = person.player
	player:SetAttribute("Reach", Config.Reach + Config.ReachPerLevel * Save.level(player, "voice"))
	local _, humanoid = rootOf(player)
	if humanoid then
		humanoid.WalkSpeed = Config.WalkSpeed + Config.SpeedPerLevel * Save.level(player, "shoes")
	end
	if person.home then
		person.home.setLevel(Save.level(player, "house"))
		task.spawn(fillHome, person.home)
	end
end

local function goHome(person)
	local root = rootOf(person.player)
	if root and person.home then
		person.player.Character:PivotTo(person.home.start)
	end
end

local function giveHome(person)
	for _, home in map.homes do
		if not home.owner then
			home.owner = person.player
			home.furnish()
			home.firstDay = Save.get(person.player, "days") == 0
			person.home = home
			home.sign.Text = person.player.DisplayName .. "'s House"
			person.player.RespawnLocation = home.spawn
			person.player:SetAttribute("Home", home.index)
			goHome(person)
			applyUpgrades(person)
			return
		end
	end
	person.player:SetAttribute("Goal", "The street is full! Help your neighbors until a house is free.")
end

local function clearHome(home)
	for _, member in home.members do
		member:destroy()
	end
	home.members = {}
	home.owner = nil
	home.wanted = nil
	home.sign.Text = "FOR RENT"
	home.clean()
	home.setDoor(false)
	home.setLevel(0)
end

-------------------------------------------------------------------------------
-- Játékosok
-------------------------------------------------------------------------------

local function onCharacter(person, character: Model)
	if not character:WaitForChild("HumanoidRootPart", 10) then
		return
	end
	task.wait(0.2)
	if people[person.player] ~= person or person.player.Character ~= character then
		return
	end
	Figures.setGroup(character, "Kids")
	goHome(person)
	applyUpgrades(person)
	if not person.welcomed then
		person.welcomed = true
		send(person.player, "Card", { small = "IN THIS HOUSE", title = "KIDS MAKE THE RULES", text = "Your parents are being naughty. Go and stop them!", style = "gold", time = 3.2 })
	end
end

local function addPlayer(player: Player)
	if people[player] then
		return
	end
	local person = { player = player, home = nil, combo = 0, dayStars = 0, dayCoins = 0, days = 0, since = os.clock(), busyUntil = 0, firsts = {}, quest = nil, questsDone = 0, questAt = 0 }
	people[player] = person
	player:SetAttribute("Goal", "")
	player:SetAttribute("Quest", "")
	player:SetAttribute("Reach", Config.Reach)
	task.spawn(Save.load, player, function()
		if people[player] == person then
			person.days = Save.get(player, "days")
			if person.home then
				person.home.firstDay = person.days == 0
			end
			applyUpgrades(person)
			task.wait(5) -- előbb lássa a családját, utána az ajándékot
			local streak = people[player] == person and Save.claimGift(player)
			if streak then
				local coins = Config.Gifts[math.min(streak, #Config.Gifts)]
				person.dayCoins += coins
				Save.add(player, coins, 0, 0)
				send(player, "Card", { small = "🎁 DAILY GIFT", title = "+" .. coins .. " COINS", text = "Day " .. streak .. " in a row! Come back tomorrow for more.", style = "gold", time = 3.5 })
				send(player, "Sound", "Report")
				Save.write(player)
			end
		end
	end)
	giveHome(person)
	Stats.step(player, 1)
	player.CharacterAdded:Connect(function(character)
		onCharacter(person, character)
	end)
	if player.Character then
		task.spawn(onCharacter, person, player.Character)
	end
end

local function first(person, step: number)
	if person.days == 0 and not person.firsts[step] then
		person.firsts[step] = true
		Stats.step(person.player, step)
	end
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	local person = people[player]
	people[player] = nil
	if person and person.home then
		clearHome(person.home)
		for _, other in people do
			if not other.home then
				giveHome(other) -- aki eddig várt, most kap házat
				break
			end
		end
	end
end)
Save.start()
Figures.prepare()
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

-------------------------------------------------------------------------------
-- A játékos döntései
-------------------------------------------------------------------------------

local function findMember(name: string)
	for _, home in map.homes do
		for _, member in home.members do
			if member.figure.model.Name == name then
				return member, home
			end
		end
	end
	return nil, nil
end

local function questEvent(person, kind: string, what: string?)
	if Quests.event(person, kind, what) then
		local coins = person.quest.coins
		person.quest = nil
		person.questsDone += 1
		person.player:SetAttribute("Quest", "✅ Mission complete!")
		earn(person.home, person.player, coins, 2, "quest")
		send(person.player, "Sound", "Report")
		person.questAt = os.clock() + 4
		if person.home then
			person.home.wanted = nil
		end
	end
end

local function choose(person, name: string, option: string)
	local player = person.player
	local now = os.clock()
	local member, home = findMember(name)
	local root = rootOf(player)
	if not member or not root or now < person.busyUntil or not member:has(option) then
		return
	end
	-- Kis ráhagyás, mert a szerver kicsit régebbi helyen látja a játékost.
	if flatDistance(root.Position, member.figure.root.Position) > player:GetAttribute("Reach") + 7 then
		return
	end
	person.busyUntil = now + 0.25
	local pay = member.spec.Pay
	local owner = home.owner
	if owner ~= player then
		-- Vendég: segíthet, de elrontani nem tudja más családját, és szobafogságot sem adhat.
		if option == "ground" or option ~= "back" and option ~= member.deed.Fix then
			member:refuse()
			person.busyUntil = now + 2
			send(player, "Sound", "Bad")
			return
		end
		member:choose(option)
		earn(nil, player, Config.HelpCoins, 0, "help")
		earn(home, owner, if option == "back" then Config.CatchCoins else Config.DeedCoins, 1, "helped", pay)
		send(player, "Sound", "Good")
		send(owner, "Toast", { text = player.DisplayName .. " helped you!", style = "good" })
		return
	end
	local deed = member.deed
	local result = member:choose(option)
	if result == "good" then
		person.combo = math.min(person.combo + 1, Config.ComboMost)
		earn(home, player, Config.DeedCoins + Config.ComboCoins * (person.combo - 1), 1, "good", pay)
		send(player, "Sound", "Good")
		first(person, 2)
		questEvent(person, "good", deed.Id)
		questEvent(person, "combo")
	elseif result == "bad" then
		person.combo = 0
		Quests.breakCombo(person)
		send(player, "Sound", "Bad")
		send(player, "Toast", { text = "Wrong! Tantrum time! Try again.", style = "danger" })
	elseif result == "ground" then
		send(player, "Grounded", { name = member.spec.Name })
		earn(home, player, Config.GroundCoins, 3, "ground", pay)
		first(person, 3)
		questEvent(person, "ground", member.spec.Kind)
	elseif result == "catch" then
		earn(home, player, Config.CatchCoins, 1, "catch", pay)
		questEvent(person, "catch")
		if member.wasLamp then
			questEvent(person, "lamp")
		end
		send(player, "Sound", "Good")
	end
end

local function buy(person, item)
	local player = person.player
	local result, price = Save.buy(player, item)
	if result == "bought" then
		send(player, "Toast", { text = item.Icon .. " " .. item.Name .. "!", style = "good" })
		send(player, "Sound", "Buy")
		Stats.spent(player, item.Id, price, Save.get(player, "coins"))
		first(person, 5)
		applyUpgrades(person)
	elseif result == "poor" then
		send(player, "Toast", { text = "You need " .. price - Save.get(player, "coins") .. " more coins.", style = "danger" })
	elseif result == "loading" then
		send(player, "Toast", { text = "Your save is still loading. Try again soon.", style = "danger" })
	end
end

event.OnServerEvent:Connect(function(player, kind, a, b)
	local person = people[player]
	if not person then
		return
	end
	if kind == "Choose" and type(a) == "string" and type(b) == "string" then
		choose(person, a, b)
	elseif kind == "Buy" and type(a) == "string" and UPGRADES[a] and os.clock() > (person.buyAt or 0) then
		person.buyAt = os.clock() + 0.2
		buy(person, UPGRADES[a])
	end
end)

-------------------------------------------------------------------------------
-- A nap
-------------------------------------------------------------------------------

local GOALS = {
	Day = "So quiet... too quiet. Get ready!",
	Dusk = "Bedtime! Will they really stay in bed?",
	Night = "Shhh... they are sleeping. For now.",
	Report = "Good job! Here is their report card.",
}

local function goalFor(person): string
	local home = person.home
	local goal = GOALS[phase]
	for _, member in home.members do
		if member:has("ground") then
			return member.spec.Name .. " did it AGAIN! Go and press GROUNDED!"
		elseif member:has("back") then
			goal = if member.state == "lamp" then "Wait... since when do we have that lamp?" else member.spec.Name .. " sneaked out of bed! Catch them!"
		elseif member.deed and member.options then
			goal = string.format(member.deed.Line, member.spec.Name) .. " Go there!"
		end
	end
	return goal
end

local function stepHomes()
	for _, home in map.homes do
		if home.owner then
			local locked = false
			for _, member in home.members do
				local ok, problem = pcall(member.step, member)
				if not ok then
					-- Egy hibás családtag ne állítsa meg az utcát: elölről kezdi a szakaszt.
					warn("[Main] Hiba egy családtagnál:", problem)
					pcall(member.setPhase, member, phase)
				end
				locked = locked or member.state == "sulk"
			end
			home.setDoor(locked)
			local person = people[home.owner]
			if person then
				home.owner:SetAttribute("Goal", goalFor(person))
				if not person.quest and os.clock() > person.questAt then
					Quests.new(person)
				end
			end
		end
	end
end

-- Igazat ad, ha letelt az idő; hamisat, ha közben mindenki elment.
local function run(name: string, seconds: number): boolean
	setPhase(name)
	if name == "Day" or name == "Night" then
		for _, person in people do
			person.quest = nil -- napszakváltáskor odaillő új küldetés jön
			person.questAt = 0
			if person.home then
				person.home.wanted = nil
			end
		end
	end
	for _, home in map.homes do
		for _, member in home.members do
			member:setPhase(name)
		end
	end
	local ends = os.clock() + seconds
	while os.clock() < ends do
		workspace:SetAttribute("TimeLeft", math.ceil(ends - os.clock()))
		stepHomes()
		task.wait(TICK)
		if next(people) == nil then
			return false
		end
	end
	return true
end

local function gradeOf(score): (string, string)
	local good = score.good + score.grounded + score.caught
	local all = good + score.bad + score.missed
	if all == 0 then
		return "?", "Did nothing. Very suspicious."
	end
	local share = good / all
	local grade = if share >= 0.9 then "A+" elseif share >= 0.75 then "A" elseif share >= 0.55 then "B" elseif share >= 0.35 then "C" else "D"
	local note
	if score.grounded > 0 then
		local endings = { "Learned nothing.", "Would do it again.", "Blames the dog.", "Still says it's unfair.", "Asked for a lawyer." }
		note = "Grounded " .. score.grounded .. "x. " .. endings[math.random(#endings)]
	elseif score.missed > good then
		note = "Got away with " .. score.missed .. " things!"
	elseif score.bad > 1 then
		note = score.bad .. " tantrums. Needs a nap."
	elseif score.caught > 1 then
		note = "Is NOT a lamp."
	else
		note = "Listens. Sometimes."
	end
	return grade, note
end

local function report()
	for _, person in people do
		local player = person.player
		if person.home then
			local rows = {}
			for _, member in person.home.members do
				local letter, note = gradeOf(member.score)
				table.insert(rows, { name = member.spec.Name, grade = letter, note = note })
			end
			local stars = person.dayStars
			if stars > 0 then
				earn(person.home, player, stars * Config.ReportCoins, 0, "report")
			end
			-- Az utolsó pillanatban érkezőnek ez még nem számít napnak.
			if os.clock() - person.since > 30 then
				Save.add(player, 0, 0, 1)
				person.days += 1
				if person.days == 1 then
					Stats.step(player, 4)
				elseif person.days == 3 then
					Stats.step(player, 6)
				end
				Stats.day(player, stars, person.days)
				person.home.firstDay = false
			end
			send(player, "Report", { day = math.max(person.days, 1), rows = rows, stars = stars, coins = person.dayCoins, time = Config.ReportTime - 1 })
		end
		Stats.earned(player, person.dayCoins, Save.get(player, "coins"))
		person.dayStars = 0
		person.dayCoins = 0
		task.spawn(Save.write, player)
	end
end

local function playDay()
	for _, home in map.homes do
		home.clean()
	end
	event:FireAllClients("Card", { small = "GOOD MORNING!", title = "KIDS MAKE THE RULES", text = "Your parents are about to be very naughty.", style = "gold", time = 2.6 })
	event:FireAllClients("Sound", "Morning")
	if not run("Day", Config.DayTime) then
		return
	end
	event:FireAllClients("Card", { small = "8 O'CLOCK", title = "BEDTIME, PARENTS!", text = "", style = "talk", time = 2.6 })
	event:FireAllClients("Sound", "Night")
	if not run("Dusk", Config.DuskTime) then
		return
	end
	event:FireAllClients("Toast", { text = "Lights out! Don't let them sneak away!", style = "talk" })
	if not run("Night", Config.NightTime) then
		return
	end
	report()
	event:FireAllClients("Sound", "Report")
	run("Report", Config.ReportTime)
end

setPhase("Day")
while true do
	if next(people) == nil then
		task.wait(0.5)
	else
		local ok, problem = pcall(playDay)
		if not ok then
			warn("[Main] Hiba a nap közben, új nap kezdődik:", problem)
			task.wait(1)
		end
	end
end
