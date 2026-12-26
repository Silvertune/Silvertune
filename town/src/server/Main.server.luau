--!nonstrict
-- A napok körforgása: szünet, szabályhirdetés, kör, eredmény.
-- Akit elvisznek, a toronyból nézi tovább, és a következő napon újra játszik.
-- Aki menet közben érkezik, azonnal beszáll a folyó napba, ha van még belőle elég.
--
-- Próbához és videózáshoz (Play előtt, a parancssorban):
--   workspace:SetAttribute("Rule", 2)        mindig ez a szabály jön (1-10), nil: véletlen
--   workspace:SetAttribute("FilmMode", true) eltünteti a feliratokat

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Map = require(script.Parent:WaitForChild("Map"))
local Rules = require(script.Parent:WaitForChild("Rules"))
local Figures = require(script.Parent:WaitForChild("Figures"))
local Save = require(script.Parent:WaitForChild("Save"))
local Stats = require(script.Parent:WaitForChild("Stats"))
local Wardrobe = require(script.Parent:WaitForChild("Wardrobe"))
local Items = require(ReplicatedStorage.Shared:WaitForChild("Items"))

local TICK = 0.1

local event = Instance.new("RemoteEvent")
event.Name = "TownEvent"
event.Parent = ReplicatedStorage

local map = Map.build(workspace)
local actors = Instance.new("Folder")
actors.Name = "Actors"
actors.Parent = map.folder

local people = {} -- játékosonként: { player, root, humanoid, alive, danger, streak, seat, graceUntil, watching,
-- days (hányadik napját játssza), dayFrom (mikor szállt be a mai napba), earned (ma szerzett pénz) }
local seats = 0
local phase = "Break" -- Break, Card, Round, Result
local today = nil -- a mai nap: { rule, endsAt, twisted }; szünetben nil
local out = {} -- akik ma már kiestek, UserId szerint: kilépéssel sem lehet újrakezdeni a napot
local wishes = {} -- videós linkről érkezők: { player, rule }, érkezési sorrendben

local function setPhase(name: string)
	phase = name
	workspace:SetAttribute("Phase", name)
end

-------------------------------------------------------------------------------
-- Hangulat
-------------------------------------------------------------------------------

local function setClock(hour: number)
	local night = hour > 19
	Lighting.ClockTime = hour
	Lighting.Brightness = if night then 0.6 else 1.6
	Lighting.Ambient = if night then Color3.fromRGB(34, 34, 58) else Color3.fromRGB(78, 56, 84)
	Lighting.OutdoorAmbient = if night then Color3.fromRGB(44, 48, 84) else Color3.fromRGB(122, 90, 118)
	Lighting.ExposureCompensation = if night then -0.1 else -0.25
	Lighting.FogColor = if night then Color3.fromRGB(26, 18, 48) else Color3.fromRGB(172, 108, 136)
	Lighting.FogStart = if night then 40 else 70
	Lighting.FogEnd = if night then 190 else 330
end

local grade = Instance.new("ColorCorrectionEffect")
grade.Saturation = 0.14
grade.Contrast = 0.1
grade.TintColor = Color3.fromRGB(255, 244, 240)
grade.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.4
bloom.Size = 22
bloom.Threshold = 1.5
bloom.Parent = Lighting

local function lampsOn()
	for _, lamp in map.lamps do
		map.setLamp(lamp, "on", false)
	end
end

setClock(17.7)
lampsOn()

-------------------------------------------------------------------------------
-- Játékosok
-------------------------------------------------------------------------------

-- A játékos jelenlegi teste, ha játszható állapotban van.
local function refresh(person): boolean
	local character = person.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	person.root = root
	person.humanoid = humanoid
	return root ~= nil and humanoid ~= nil and humanoid.Health > 0
end

local function place(person, frame: CFrame)
	if refresh(person) then
		person.root.Anchored = false
		person.player.Character:PivotTo(frame)
	end
end

local function setAlive(person, alive: boolean)
	person.alive = alive
	person.danger = 0
	person.guiltyUntil = 0
	person.player:SetAttribute("Guilty", false)
	person.player:SetAttribute("Alive", alive)
	person.player:SetAttribute("Danger", 0)
	person.player:SetAttribute("Smile", false)
	person.player:SetAttribute("Watched", false)
	person.player:SetAttribute("Waving", false)
	person.player:SetAttribute("Goal", "")
end

-- A Felügyelő nem "él": rá nem vonatkozik a szabály, és nem lehet elkapni.
local function endWarden(person)
	if not person.warden then
		return
	end
	person.warden = false
	person.player:SetAttribute("Role", "")
	person.player:SetAttribute("Goal", "")
	local character = person.player.Character
	local costume = character and character:FindFirstChild("Costume")
	if costume then
		costume:Destroy()
	end
	if person.humanoid and person.humanoid.Parent then
		person.humanoid.WalkSpeed = person.speed
	end
end

-- Mára kiesett: a toronyból nézi tovább.
local function drop(person)
	setAlive(person, false)
	person.streak = 0
	person.player:SetAttribute("Streak", 0)
	out[person.player.UserId] = true
end

local function toPlaza(person)
	person.watching = false
	place(person, map.plazaSpot(person.seat))
end

local function toTower(person)
	person.watching = true
	place(person, map.gallerySpot(person.seat))
end

local function canJoin(person): boolean
	if not today or out[person.player.UserId] then
		return false
	end
	return phase == "Card" or phase == "Round" and today.endsAt - os.clock() >= (today.rule.JoinTime or Config.JoinTime)
end

local joinDay -- lentebb, mert a szabályoknak is szólnia kell

local function onCharacter(person)
	local player = person.player
	local character = player.Character
	if not (character and character:WaitForChild("HumanoidRootPart", 10)) then
		return
	end
	task.wait(0.2)
	if people[player] ~= person or player.Character ~= character then
		return
	end
	if person.alive and phase == "Round" then
		drop(person) -- menet közben újraéledt
	elseif person.warden then
		endWarden(person)
		out[player.UserId] = true
	end
	if person.alive then
		toPlaza(person) -- a szabály hirdetése közben ért ide a karaktere
	elseif canJoin(person) then
		joinDay(person)
	elseif phase == "Round" then
		toTower(person)
		if not out[player.UserId] then
			player:SetAttribute("Goal", "This day is almost over. You're in the next one!")
		end
	else
		toPlaza(person)
	end
	-- Aki videóról jött, tudja meg, hogy az ő szabálya is sorra kerül.
	for _, wish in wishes do
		if wish.player == player and phase == "Round" then
			task.wait(4.5)
			event:FireClient(player, "Toast", { text = "Coming up: " .. Rules[wish.rule].Title, style = "talk" })
			break
		end
	end
end

-- A videók linkje magában hordozza, melyik szabályról szólt a videó (például "3").
local function wishOf(player: Player): number?
	local ok, data = pcall(function()
		return player:GetJoinData().LaunchData
	end)
	if ok and type(data) == "string" and #data <= 40 then
		local rule = tonumber(string.match(data, "%d+"))
		if rule and Rules[rule] then
			return rule
		end
	end
	return nil
end

local function addPlayer(player: Player)
	if people[player] then
		return
	end
	seats += 1
	local person = { player = player, root = nil, humanoid = nil, alive = false, danger = 0, streak = 0, seat = seats, graceUntil = 0, watching = false, days = 0, dayFrom = 0, earned = 0, shopAt = 0, warden = false, wardenDay = 0, guiltyUntil = 0, stunUntil = 0, caught = 0 }
	people[player] = person
	player:SetAttribute("Streak", 0)
	setAlive(person, false)
	task.spawn(Save.load, player)
	Wardrobe.watch(player)
	Stats.step(player, 1)
	local wish = wishOf(player)
	if wish then
		table.insert(wishes, { player = player, rule = wish })
	end
	player.CharacterAdded:Connect(function()
		onCharacter(person)
	end)
	if player.Character then
		task.spawn(onCharacter, person)
	end
end

Players.PlayerAdded:Connect(addPlayer)
-- Beszállt a mai napba (a kezdetén vagy menet közben).
local function countDay(person)
	person.days += 1
	person.dayFrom = os.clock()
	person.earned = 0
	if person.days == 1 then
		Stats.step(person.player, 2)
	elseif person.days == 2 then
		Stats.step(person.player, 4)
	elseif person.days == 5 then
		Stats.step(person.player, 6)
	end
end

local function dayResult(person, result: string)
	Stats.day(person.player, today.rule.Id, result, math.max(0, os.clock() - person.dayFrom), person.days)
end

local function earn(person, coins: number, streak: number?)
	person.earned += coins
	Save.add(person.player, coins, streak)
end

Players.PlayerRemoving:Connect(function(player)
	local person = people[player]
	if person and person.alive and phase == "Round" then
		dayResult(person, "Quit")
	end
	people[player] = nil
end)
Save.start()
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

local ctx = { map = map, folder = actors, state = nil, allDone = false, timeLeft = 0 } -- lentebb telik meg

local ITEMS = {}
for _, item in Items do
	ITEMS[item.Id] = item
end

local function shop(player: Player, person, item)
	local now = os.clock()
	if now - person.shopAt < 0.2 then
		return
	end
	person.shopAt = now
	local result = Save.pick(player, item)
	if result == "bought" then
		event:FireClient(player, "Toast", { text = item.Name .. " is yours!", style = "good" })
		event:FireClient(player, "Sound", "Good")
		Stats.spent(player, item.Id, item.Price, Save.coins(player))
	elseif result == "poor" then
		event:FireClient(player, "Toast", { text = "You need " .. item.Price - Save.coins(player) .. " more coins.", style = "danger" })
	elseif result == "loading" then
		event:FireClient(player, "Toast", { text = "Your save is still loading. Try again later.", style = "danger" })
	elseif result then
		event:FireClient(player, "Sound", "Tick")
	end
end

local grab -- lentebb: a játékos Felügyelő elkap valakit
local choice = nil -- szabályválasztás a szünetben: { person, rules, picked }

event.OnServerEvent:Connect(function(player, kind, value)
	if kind == "Look" and (value == "down" or value == "up" or value == "level") then
		player:SetAttribute("Look", value) -- merre néz a kamerája
	elseif kind == "Pick" and people[player] and choice and choice.person == people[player] and type(value) == "number" and choice.rules[value] then
		choice.picked = choice.rules[value]
	elseif kind == "Act" and phase == "Round" and people[player] and people[player].warden then
		grab(people[player])
	elseif kind == "Act" and phase == "Round" and today and today.rule.act then
		local person = ctx.find(player)
		if person then
			today.rule.act(ctx, person)
		end
	end
	if kind == "Shop" and people[player] and type(value) == "string" and ITEMS[value] then
		shop(player, people[player], ITEMS[value])
	end
	if kind == "Smile" and people[player] and people[player].alive and workspace:GetAttribute("CanSmile") then
		local energy = player:GetAttribute("SmileEnergy") or 1
		player:SetAttribute("Smile", value == true and energy > 0.15)
	end
end)

-------------------------------------------------------------------------------
-- Amit a szabályok használhatnak
-------------------------------------------------------------------------------

function ctx.living()
	local list = {}
	for _, person in people do
		if person.alive then
			if refresh(person) then
				table.insert(list, person)
			else
				drop(person)
			end
		end
	end
	return list
end

-- Aki menet közben szállt be, azt az első pár másodpercben semmi nem bánthatja.
function ctx.protected(person): boolean
	return os.clock() < person.graceUntil
end

function ctx.find(player: Player)
	local person = people[player]
	return if person and person.alive and refresh(person) then person else nil
end

-- text, style: "danger", "good" vagy "talk"; player nélkül mindenki látja
function ctx.toast(text: string, style: string, player: Player?)
	if player then
		event:FireClient(player, "Toast", { text = text, style = style })
	else
		event:FireAllClients("Toast", { text = text, style = style })
	end
end

function ctx.sound(name: string, player: Player?)
	if player then
		event:FireClient(player, "Sound", name)
	else
		event:FireAllClients("Sound", name)
	end
end

function ctx.setGoal(player: Player, text: string)
	player:SetAttribute("Goal", text)
end

local function showDanger(person)
	person.player:SetAttribute("Danger", math.floor(person.danger * 20 + 0.5) / 20)
end

-- Ennyi ideig látszik rajta, hogy megszegte a szabályt, és elkaphatja a játékos Felügyelő.
function ctx.guilty(person, seconds: number)
	person.guiltyUntil = math.max(person.guiltyUntil, os.clock() + seconds)
end

function ctx.setDanger(person, danger: number)
	person.danger = math.clamp(danger, 0, 1)
	showDanger(person)
end

function ctx.catch(person, reason: string)
	if not person.alive then
		return
	end
	local streak = person.streak
	dayResult(person, "Caught")
	drop(person)
	event:FireClient(person.player, "Caught", { reason = reason, days = streak })
	event:FireAllClients("Toast", { text = person.player.DisplayName .. " was taken.", style = "danger" })
	task.spawn(function()
		if not refresh(person) then
			return
		end
		local root = person.root
		root.Anchored = true
		local figure = Figures.behind(root, actors)
		task.wait(1.8)
		figure.model:Destroy()
		if root.Parent then
			root.Anchored = false
		end
		if people[person.player] ~= person then
			return -- közben kilépett
		elseif phase == "Round" or phase == "Result" then
			toTower(person)
		else
			toPlaza(person)
		end
	end)
end

function ctx.fill(person, dt: number, seconds: number, reason: string)
	if not person.alive or ctx.protected(person) then
		return
	end
	person.danger = math.min(1, person.danger + dt / seconds)
	if person.danger >= Config.Warden.GuiltyFrom then
		ctx.guilty(person, Config.Warden.GuiltyTime)
	end
	showDanger(person)
	if person.danger >= 1 then
		ctx.catch(person, reason)
	end
end

function ctx.drain(person, dt: number)
	if person.danger > 0 then
		person.danger = math.max(0, person.danger - dt * 0.8)
		showDanger(person)
	end
end

-------------------------------------------------------------------------------
-- Játékos Felügyelő: csak azt viheti el, aki épp megszegi a szabályt
-------------------------------------------------------------------------------

local WARDEN = Config.Warden
local dayCount = 0

local function startWarden()
	local ready = {}
	for _, person in people do
		if refresh(person) then
			table.insert(ready, person)
		end
	end
	if #ready < WARDEN.Players then
		return
	end
	-- Az kerül sorra, aki a legrégebben volt; azonos esetben a véletlen dönt.
	local chosen = nil
	for _, person in ready do
		person.luck = person.wardenDay + math.random()
		if not chosen or person.luck < chosen.luck then
			chosen = person
		end
	end
	chosen.warden = true
	chosen.wardenDay = dayCount
	chosen.caught = 0
	chosen.earned = 0
	chosen.stunUntil = 0
	chosen.speed = chosen.humanoid.WalkSpeed
	chosen.humanoid.WalkSpeed = WARDEN.Speed
	Figures.costume(chosen.player.Character)
	chosen.player:SetAttribute("Role", "Warden")
end

function grab(warden)
	local now = os.clock()
	if now < warden.stunUntil or not refresh(warden) then
		return
	end
	local best, bestGuilty, bestDistance = nil, false, WARDEN.Reach
	for _, person in ctx.living() do
		local offset = person.root.Position - warden.root.Position
		local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
		local guilty = now < person.guiltyUntil
		-- A szabályszegő előnyt élvez a mellette álló ártatlannal szemben.
		if distance < WARDEN.Reach and not ctx.protected(person) and (not best or guilty and not bestGuilty or guilty == bestGuilty and distance < bestDistance) then
			best, bestGuilty, bestDistance = person, guilty, distance
		end
	end
	if not best then
		return
	elseif bestGuilty then
		warden.caught += 1
		warden.stunUntil = now + 1
		earn(warden, WARDEN.Coins)
		event:FireClient(warden.player, "Toast", { text = "GOT THEM! +" .. WARDEN.Coins .. " coins", style = "good" })
		event:FireClient(warden.player, "Sound", "Good")
		ctx.catch(best, "The Warden saw you break the rule.")
	else
		warden.stunUntil = now + WARDEN.StunTime
		event:FireClient(warden.player, "Toast", { text = "They followed the rule. You're slowed down.", style = "danger" })
	end
end

local function stepWarden()
	local now = os.clock()
	local wanted = 0
	for _, person in ctx.living() do
		local guilty = now < person.guiltyUntil and not ctx.protected(person)
		person.player:SetAttribute("Guilty", guilty)
		wanted += if guilty then 1 else 0
	end
	for _, person in people do
		if person.warden then
			if not refresh(person) then
				endWarden(person)
				out[person.player.UserId] = true
			else
				local stunned = now < person.stunUntil
				person.humanoid.WalkSpeed = if stunned then WARDEN.StunSpeed else WARDEN.Speed
				person.player:SetAttribute("Goal", if stunned then "Wait..." elseif wanted > 0 then "Someone is breaking the rule!" else "Caught: " .. person.caught .. ". Watch them closely")
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Levelek: ezekért érdemes elindulni a biztos helyről
-------------------------------------------------------------------------------

local letters = {}

local function dropLetter()
	local spot = map.letterSpots[math.random(#map.letterSpots)]
	for _, other in letters do
		if (other.Position - spot).Magnitude < 3 then
			return
		end
	end
	local letter = Instance.new("Part")
	letter.Name = "Letter"
	letter.Anchored = true
	letter.CanCollide = false
	letter.CanTouch = false
	letter.CanQuery = false
	letter.Size = Vector3.new(1.8, 1.2, 0.15)
	letter.Color = Color3.fromRGB(255, 244, 214)
	letter.Material = Enum.Material.Neon
	letter.CFrame = CFrame.new(spot) * CFrame.Angles(math.rad(-15), math.random() * 6, 0)
	letter.Parent = actors
	local seal = Instance.new("Part")
	seal.Name = "Seal"
	seal.Anchored = true
	seal.CanCollide = false
	seal.CanTouch = false
	seal.CanQuery = false
	seal.Size = Vector3.new(0.45, 0.45, 0.2)
	seal.Color = Color3.fromRGB(200, 50, 60)
	seal.CFrame = letter.CFrame
	seal.Parent = letter
	table.insert(letters, letter)
end

local function clearLetters()
	for _, letter in letters do
		letter:Destroy()
	end
	letters = {}
end

local function collectLetters()
	for index = #letters, 1, -1 do
		for _, person in ctx.living() do
			local offset = person.root.Position - letters[index].Position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude < 4 then
				letters[index]:Destroy()
				table.remove(letters, index)
				earn(person, Config.LetterCoins)
				ctx.sound("Letter", person.player)
				break
			end
		end
	end
	if #letters < Config.LetterCount and math.random() < 0.05 then
		dropLetter()
	end
end

-------------------------------------------------------------------------------
-- Egy nap
-------------------------------------------------------------------------------

local order = {}
local lastRule = nil

-- A legrégebben várakozó kérés, ami nem a tegnapi szabály (hogy egy felkapott videó
-- se ismételje végtelenül ugyanazt azoknak, akik már bent vannak).
local function nextWish(): number?
	for index, wish in wishes do
		if wish.rule ~= lastRule and people[wish.player] then
			return wish.rule
		end
	end
	return nil
end

local function forgetWishes(rule: number?)
	for index = #wishes, 1, -1 do
		if wishes[index].rule == rule or not people[wishes[index].player] then
			table.remove(wishes, index)
		end
	end
end

-- A sor feltöltése: mindegyik szabály sorra kerül, mielőtt bármelyik ismétlődne.
local function refill()
	local first = if lastRule then nil else Config.FirstRule
	for index = 1, #Rules do
		if index ~= first then
			table.insert(order, math.random(#order + 1), index)
		end
	end
	if first then
		table.insert(order, first)
	elseif order[#order] == lastRule then
		order[1], order[#order] = order[#order], order[1]
	end
end

-- Aki tegnap a legtovább bírta, a következő szabályokból választhat. Videós kérés előbbre való.
local function offerChoice()
	choice = nil
	if not lastRule or nextWish() or workspace:GetAttribute("Rule") then
		return
	end
	local best = nil
	for _, person in people do
		if person.streak > 0 and (not best or person.streak > best.streak) then
			best = person
		end
	end
	if not best then
		return
	end
	if #order < Config.Choices then
		local rest = order
		order = {}
		refill()
		for index = #order, 1, -1 do
			if table.find(rest, order[index]) then
				table.remove(order, index)
			end
		end
		for _, rule in rest do
			table.insert(order, rule)
		end
	end
	local rules, titles = {}, {}
	for index = #order, 1, -1 do
		if order[index] ~= lastRule and #rules < Config.Choices then
			table.insert(rules, order[index])
			table.insert(titles, Rules[order[index]].Title)
		end
	end
	choice = { person = best, rules = rules, picked = nil }
	event:FireClient(best.player, "Choose", titles)
	event:FireAllClients("Toast", { text = best.player.DisplayName .. " is choosing tomorrow's rule...", style = "talk" })
end

local function nextRule()
	local forced = workspace:GetAttribute("Rule")
	if type(forced) == "number" and Rules[forced] then
		return Rules[forced]
	end
	if #order == 0 then
		refill()
	end
	local chosen = nextWish() or (choice and choice.picked)
	if chosen then
		for index = #order, 1, -1 do
			if order[index] == chosen then
				table.remove(order, index)
			end
		end
	else
		chosen = table.remove(order)
	end
	lastRule = chosen
	forgetWishes(chosen)
	return Rules[chosen]
end

local function countdown(seconds: number)
	for left = seconds, 1, -1 do
		workspace:SetAttribute("TimeLeft", left)
		task.wait(1)
	end
	workspace:SetAttribute("TimeLeft", 0)
end

local function card(small: string, title: string, text: string, style: string, seconds: number, player: Player?)
	local payload = { small = small, title = title, text = text, style = style, time = seconds }
	if player then
		event:FireClient(player, "Card", payload)
	else
		event:FireAllClients("Card", payload)
	end
end

function joinDay(person)
	local rule = today.rule
	setAlive(person, true)
	toPlaza(person)
	countDay(person)
	for index = #wishes, 1, -1 do
		if wishes[index].player == person.player and Rules[wishes[index].rule] == rule then
			table.remove(wishes, index) -- épp az ő szabálya megy
		end
	end
	if phase == "Card" then
		card("IN THIS TOWN, TODAY", rule.Title, rule.Hint, "rule", 4, person.player)
		return
	end
	person.graceUntil = os.clock() + Config.JoinGrace
	card("IN THIS TOWN, TODAY", rule.Title, if today.twisted then rule.Hint .. "\n" .. rule.Twist else rule.Hint, "rule", 4, person.player)
	ctx.timeLeft = today.endsAt - os.clock()
	if rule.join then
		rule.join(ctx, person)
	end
end

local function anyoneReady(): boolean
	for _, person in people do
		if refresh(person) then
			return true
		end
	end
	return false
end

local firstDay = true

local function playDay()
	setPhase("Break")
	workspace:SetAttribute("RuleTitle", "")
	map.setBoards("TOMORROW HAS A NEW RULE")
	offerChoice()
	countdown(if firstDay then Config.FirstBreak else Config.IntermissionTime)
	while not anyoneReady() do
		task.wait(0.5) -- lassan töltő játékosnál ne múljon el üresen a nap
		if next(people) == nil then
			return
		end
	end
	firstDay = false

	local rule = nextRule()
	local chooser = if choice and choice.picked and Rules[choice.picked] == rule and people[choice.person.player] then choice.person.player.DisplayName else nil
	choice = nil
	event:FireAllClients("Choose", nil)
	dayCount += 1
	today = { rule = rule, endsAt = math.huge, twisted = false }
	out = {}
	setClock(rule.Clock)
	map.setBoards(rule.Title)
	workspace:SetAttribute("RuleTitle", rule.Title)
	setPhase("Card")
	if rule.Warden then
		startWarden()
	end
	for _, person in people do
		-- Akinek most töltődik be a karaktere, az onCharacter-ben száll be.
		if person.warden then
			toPlaza(person)
			card("TODAY YOU ARE", "THE WARDEN", "The rule: " .. rule.Title .. "\nCatch whoever breaks it.", "danger", Config.CardTime, person.player)
		elseif refresh(person) then
			person.graceUntil = 0
			setAlive(person, true)
			toPlaza(person)
			countDay(person)
			card(if chooser then "TODAY, " .. string.upper(chooser) .. " MAKES THE RULES" else "IN THIS TOWN, TODAY", rule.Title, rule.Hint, "rule", Config.CardTime, person.player)
		end
	end
	ctx.sound("Bell")
	countdown(Config.CardTime)

	ctx.allDone = false
	ctx.state = nil
	for _ = 1, Config.LetterCount do
		dropLetter()
	end
	for _, person in people do
		if person.alive and not refresh(person) then
			setAlive(person, false) -- a hirdetés közben halt meg: újraéledve még beszállhat
		end
	end
	ctx.timeLeft = rule.Duration
	rule.start(ctx)
	local started = os.clock()
	local last = started
	today.endsAt = started + rule.Duration
	workspace:SetAttribute("TimeLeft", rule.Duration)
	setPhase("Round")
	while true do
		task.wait(TICK)
		local now = os.clock()
		local elapsed = now - started
		ctx.timeLeft = rule.Duration - elapsed
		rule.step(ctx, math.min(now - last, 0.5))
		last = now
		stepWarden()
		collectLetters()
		workspace:SetAttribute("TimeLeft", math.max(0, math.ceil(rule.Duration - elapsed)))
		if not today.twisted and elapsed > rule.Duration * (rule.TwistAt or 0.45) then
			today.twisted = true
			card("THE RULE HAS CHANGED", rule.Twist, "", "danger", 3)
			ctx.sound("Twist")
			rule.twist(ctx)
		end
		if elapsed >= rule.Duration or #ctx.living() == 0 or ctx.allDone then
			break
		end
	end

	setPhase("Result")
	rule.finish(ctx)
	ctx.state = nil
	for _, person in people do
		if person.warden then
			endWarden(person)
			earn(person, WARDEN.BaseCoins)
			card("YOU WERE THE WARDEN", if person.caught == 1 then "1 CAUGHT" else person.caught .. " CAUGHT", "+" .. WARDEN.BaseCoins + person.caught * WARDEN.Coins .. " coins", "good", Config.ResultTime - 1, person.player)
			person.wasWarden = true
		end
	end
	clearLetters()
	local survivors = 0
	for _, person in ctx.living() do
		survivors += 1
		person.streak += 1
		person.player:SetAttribute("Streak", person.streak)
		local coins = Config.SurviveCoins + Config.StreakCoins * math.min(person.streak - 1, 10)
		earn(person, coins, person.streak)
		dayResult(person, "Survived")
		card("DAY " .. person.streak, "YOU SURVIVED", "+" .. coins .. " coins", "good", Config.ResultTime - 1, person.player)
		ctx.sound("Good", person.player)
	end
	for _, person in people do
		if person.wasWarden then
			person.wasWarden = nil
			Stats.earned(person.player, person.earned, Save.coins(person.player))
			person.earned = 0
		elseif not person.alive then
			card("THE DAY IS OVER", if survivors == 1 then "1 SURVIVOR" else survivors .. " SURVIVORS", "You're back tomorrow.", "rule", Config.ResultTime - 1, person.player)
		end
		if person.dayFrom > 0 then
			Stats.earned(person.player, person.earned, Save.coins(person.player))
			if person.days == 1 then
				Stats.step(person.player, 3)
			elseif person.days == 3 then
				Stats.step(person.player, 5)
			end
			person.dayFrom = 0
		end
		task.spawn(Save.write, person.player)
	end
	workspace:SetAttribute("RuleTitle", "")
	task.wait(Config.ResultTime)
	today = nil
	setClock(17.7)
	for _, person in people do
		setAlive(person, false)
		if person.watching then
			toPlaza(person)
		end
	end
end

-- Ha egy nap közben váratlan hiba történik, ne álljon meg a szerver: eltakarít, és jön a következő nap.
local function cleanUp(problem)
	warn("[Main] Hiba a nap közben, új nap kezdődik:", problem)
	for _, person in people do
		endWarden(person)
		setAlive(person, false) -- előbb, hogy a finish() senkit ne büntessen
	end
	if today and ctx.state then
		pcall(today.rule.finish, ctx)
	end
	today = nil
	choice = nil
	ctx.state = nil
	letters = {}
	actors:ClearAllChildren()
	for _, name in { "Hunter", "CanSmile", "CanWave", "Freeze", "Sky" } do
		workspace:SetAttribute(name, nil)
	end
	setClock(17.7)
	lampsOn()
	setPhase("Break")
	for _, person in people do
		toPlaza(person)
	end
end

Figures.prepare()
while true do
	if next(people) == nil then
		task.wait(1)
	else
		local ok, problem = pcall(playDay)
		if not ok then
			cleanUp(problem)
			task.wait(1)
		end
	end
end
