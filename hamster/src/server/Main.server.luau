--!nonstrict
-- A játék menete. Közös a szerveren: a hörcsög mérete, fajtája, hangulata, a pálya és az ételek.
-- A játékosé: a hátizsák, a pénz, a fejlesztések és a csillagok. Kilövéskor senkitől nem veszünk el semmit.
-- Az állapot attribútumokban megy a kliensekhez, az egyszeri események a HamsterEvent csatornán.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FoodLook = require(Shared:WaitForChild("FoodLook"))
local Motion = require(Shared:WaitForChild("Motion"))
local Shapes = require(Shared:WaitForChild("Shapes"))
local Field = require(script.Parent:WaitForChild("Field"))
local Map = require(script.Parent:WaitForChild("Map"))
local Save = require(script.Parent:WaitForChild("Save"))
local Stats = require(script.Parent:WaitForChild("Stats"))

local event = Instance.new("RemoteEvent")
event.Name = "HamsterEvent"
event.Parent = ReplicatedStorage

local TICK = 0.1
local STACK = 14 -- ennyi étel látszik a hátizsák tetején

local map = Map.build()
Field.start(map)

local people = {} -- player -> { bag, stack, helperAt, fedAt, earned, hitAt }
local startedAt = os.clock()

-- food: ennyit evett eddig összesen (fajtától független mértékben); age: hány napos
local pet = { species = 1, food = 0, age = 0 }
local stage, height = 1, Config.Stages[1].Height
local mode, modeAt, turn = "", 0, 0
local fed = {} -- UserId -> hány falatot adott ennek a hörcsögnek
local lastFed = os.clock()
local craving = nil

-- Összesen ennyi étel kell az egyes méretekhez; az utolsó után kilövés.
local thresholds = { 0 }
for index, size in Config.Stages do
	thresholds[index + 1] = thresholds[index] + size.Need
end
local FULL = thresholds[#Config.Stages + 1]

-------------------------------------------------------------------------------
-- Segédek
-------------------------------------------------------------------------------

local function rootOf(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and humanoid and humanoid.Health > 0 then root else nil
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function outward(from: Vector3, center: Vector3): Vector3
	local away = Vector3.new(from.X - center.X, 0, from.Z - center.Z)
	return if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)
end

local function toast(player: Player?, text: string, style: string)
	if player then
		event:FireClient(player, "Toast", { text = text, style = style })
	else
		event:FireAllClients("Toast", { text = text, style = style })
	end
end

local function setMode(name: string, angle: number?)
	mode, modeAt, turn = name, workspace:GetServerTimeNow(), angle or 0
	workspace:SetAttribute("Turn", turn)
	workspace:SetAttribute("ModeAt", modeAt)
	workspace:SetAttribute("Mode", mode)
	map.hull.CanCollide = mode ~= "Roll" and mode ~= "Launch"
end

local function headcount(): number
	local count = 0
	for _ in people do
		count += 1
	end
	return count
end

-- Hányan etetnek éppen. Többen gyorsabban növelik, de nem annyiszor gyorsabban, ahányan vannak.
local function crowd(): number
	local count, now = 0, os.clock()
	for _, person in people do
		if now - person.fedAt < 60 then
			count += 1
		end
	end
	return math.max(1, count)
end

-- Ennyiszer több pénzt kap ez a játékos mindenért.
local function moneyRate(player: Player): number
	local session = Save.get(player)
	local stars = if session then session.stars else 0
	return Config.effect("sauce", Save.level(player, "sauce")) * (1 + Config.StarBonus * stars) * Config.species(pet.species).Coins
end

local function pay(player: Player, amount: number, bites: number?)
	local person = people[player]
	if person then
		Save.add(player, amount, bites)
		person.earned += amount
		event:FireClient(player, "Gain", { amount = amount })
	end
end

-------------------------------------------------------------------------------
-- A hörcsög mérete
-------------------------------------------------------------------------------

local function measure()
	stage = #Config.Stages
	while stage > 1 and pet.food < thresholds[stage] do
		stage -= 1
	end
	local size = Config.Stages[stage]
	local goal = if Config.Stages[stage + 1] then Config.Stages[stage + 1].Height else Config.FinalHeight
	local progress = math.clamp((pet.food - thresholds[stage]) / size.Need, 0, 1)
	height = size.Height + (goal - size.Height) * progress
	local radius = Motion.radius(height)
	map.hull.Size = Vector3.new(height * 0.9, radius * 2, radius * 2)
	map.hull.CFrame = CFrame.new(0, height * 0.45, 0) * CFrame.Angles(0, 0, math.rad(90))
	workspace:SetAttribute("Species", pet.species)
	workspace:SetAttribute("Stage", stage)
	workspace:SetAttribute("Height", height)
	workspace:SetAttribute("Progress", progress)
end

local STAGE_TEXT = {
	[4] = "He learned to roll. Get out of the way!",
	[6] = "He is taller than the houses!",
	[8] = "One last feast and he takes off!",
}

local function stageUp()
	local opened = STAGE_TEXT[stage] or ""
	for _, food in Config.Foods do
		if food.Stage == stage then
			opened = food.Place .. " is open! " .. food.Name .. " are worth more."
			if food.Id == "cheese" or food.Id == "pizza" then
				opened = food.Place .. " is open! " .. food.Name .. " is worth more."
			end
		end
	end
	Map.setGates(map, stage)
	Field.clean(stage, Motion.radius(height))
	Field.grow(stage, Motion.radius(height), headcount(), true)
	event:FireAllClients("Card", { small = "HE GREW!", title = Config.Stages[stage].Name .. " SIZE", text = opened, style = "sun", time = 3.5 })
	event:FireAllClients("Sound", "Grow")
	for player in people do
		pay(player, math.floor(Config.bestFood(stage).Coins * 10 * moneyRate(player)))
		Stats.grew(player, Config.Stages[stage].Name, Config.species(pet.species).Id, os.clock() - startedAt)
	end
end

-------------------------------------------------------------------------------
-- Etetés
-------------------------------------------------------------------------------

-- Egy játékos ad neki néhány falatot. Visszaadja, mennyi pénz jár érte.
local function bite(player: Player, person, kinds: { string }, fromHelper: boolean)
	local now = os.clock()
	local hungry = workspace:GetAttribute("Hungry") == true
	local rate = moneyRate(player) * (if hungry then 2 else 1)
	local sauce = Config.effect("sauce", Save.level(player, "sauce"))
	local need = Config.species(pet.species).Need
	local best, size = Config.bestFood(stage), Config.Stages[stage]
	person.fedAt = now
	local share = 1 / (1 + 0.45 * (crowd() - 1))
	local coins = 0
	for _, kind in kinds do
		local food = Config.food(kind)
		local worth = if food then 1 else Config.GoldenNut
		food = food or best
		local wanted = kind == craving
		coins += math.max(1, math.floor(food.Coins * worth * rate * (if wanted then Config.CravingBonus else 1) + 0.5))
		local grown = food.Grow * worth * sauce / need * (if wanted or hungry then 2 else 1)
		pet.food = math.min(FULL, pet.food + math.min(grown, size.Need / size.Bites) * share)
	end
	lastFed = now
	if hungry then
		workspace:SetAttribute("Hungry", false)
		toast(nil, "Yum! He is happy again", "leaf")
	end
	local id = player.UserId
	fed[id] = (fed[id] or 0) + #kinds
	pay(player, coins, #kinds)
	event:FireAllClients("Fed", { who = id, kind = kinds[1], count = #kinds, helper = fromHelper })
	local session = Save.get(player)
	if session then
		if not person.stepFed then
			person.stepFed = true
			Stats.step(player, 3)
		elseif session.bites >= 100 and not person.stepHundred then
			person.stepHundred = true
			Stats.step(player, 5)
		end
	end
	local before = stage
	measure()
	if stage > before then
		stageUp()
	end
end

-------------------------------------------------------------------------------
-- Hátizsák: ami benne van, az látszik is a játékos hátán
-------------------------------------------------------------------------------

local function wear(character, root, part: Part, offset: CFrame)
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
	part.Massless = true
	part.Anchored = false
end

local function packSize(player: Player): number
	return 0.75 + 0.025 * Save.level(player, "bag")
end

local function restack(player: Player, person)
	local character, root = player.Character, rootOf(player)
	if not root then
		return
	end
	local size = packSize(player)
	local shown = math.min(#person.bag, STACK)
	for index = #person.stack, 1, -1 do
		local food = person.stack[index]
		if index > shown or food.kind ~= person.bag[index] then
			food.model:Destroy()
			table.remove(person.stack, index)
		end
	end
	for index = #person.stack + 1, shown do
		local offset = CFrame.new(math.sin(index * 2.3) * 0.15, size + 0.1 + index * 0.85, 0.7 + size * 0.5) * CFrame.Angles(0, index * 1.3, 0)
		local food = FoodLook.build(person.bag[index], root.CFrame * offset, 0.5, character)
		for _, piece in food.pieces do
			wear(character, root, piece.part, offset * piece.offset)
		end
		person.stack[index] = { kind = person.bag[index], model = food.model }
	end
	player:SetAttribute("Bag", #person.bag)
end

local function dress(player: Player, person)
	local character, root = player.Character, rootOf(player)
	if not root then
		return
	end
	local old = character:FindFirstChild("Pack")
	if old then
		old:Destroy()
	end
	for _, food in person.stack do
		food.model:Destroy()
	end
	person.stack = {}
	local pack = Instance.new("Model")
	pack.Name = "Pack"
	pack.Parent = character
	local size = packSize(player)
	local at = CFrame.new(0, 0.2, 0.6 + size * 0.5)
	wear(character, root, Shapes.deco(pack, "Bag", Vector3.new(1.9, 2, 1.1) * size, root.Position, Config.Colors.berry), at)
	wear(character, root, Shapes.deco(pack, "Pocket", Vector3.new(1.3, 0.9, 0.3) * size, root.Position, Config.Colors.sun), at * CFrame.new(0, -0.35 * size, 0.65 * size))
	wear(character, root, Shapes.deco(pack, "Flap", Vector3.new(2, 0.35, 1.2) * size, root.Position, Config.Colors.sky), at * CFrame.new(0, 1.05 * size, 0))
	restack(player, person)
end

local function applySpeed(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.effect("speed", Save.level(player, "speed"))
	end
end

-------------------------------------------------------------------------------
-- Események: sóvárgás, büfi, ásítás, gurulás
-------------------------------------------------------------------------------

local function push(player: Player, root, center: Vector3, out: number, up: number)
	event:FireClient(player, "Push", { velocity = outward(root.Position, center) * out + Vector3.new(0, up, 0) })
end

-- Amit a szája kifúj: a közelben állókat elrepíti.
local function blow(reach: number, out: number, up: number)
	for player in people do
		local root = rootOf(player)
		if root and flat(root.Position, Vector3.new(0, 0, 0)) < Motion.radius(height) + reach then
			push(player, root, Vector3.new(0, 0, 0), out, up)
		end
	end
end

local EVENTS = {
	Craving = function()
		local options = {}
		for _, food in Config.Foods do
			if food.Stage <= stage then
				table.insert(options, food)
			end
		end
		-- Az új ételekből gyakrabban kér.
		local food = options[math.max(1, #options - math.random(0, 2))]
		craving = food.Id
		workspace:SetAttribute("CravingEnd", workspace:GetServerTimeNow() + Config.CravingTime)
		workspace:SetAttribute("Craving", craving)
		toast(nil, "He wants " .. food.Name .. "! x" .. Config.CravingBonus .. " coins", "sun")
		event:FireAllClients("Sound", "Ask")
		task.wait(Config.CravingTime)
		craving = nil
		workspace:SetAttribute("Craving", nil)
	end,
	Burp = function()
		setMode("Burp")
		task.wait(Motion.BlowAt)
		event:FireAllClients("Sound", "Burp")
		blow(12, 45, 40)
		Field.nuts(5 + 2 * headcount(), Motion.radius(height))
		toast(nil, "BUUURP! Golden nuts!", "sun")
		task.wait(Motion.BlowTime - Motion.BlowAt)
		setMode("Idle")
	end,
	Yawn = function()
		setMode("Yawn")
		toast(nil, "He is yawning... hold on!", "sky")
		task.wait(Motion.BlowAt)
		event:FireAllClients("Sound", "Yawn")
		blow(26, 75, 45)
		task.wait(Motion.BlowTime - Motion.BlowAt)
		setMode("Idle")
	end,
	Roll = function()
		setMode("Roll", math.random() * math.pi * 2)
		toast(nil, "WATCH OUT! He wants to roll!", "berry")
		event:FireAllClients("Sound", "Warn")
		local hit = {}
		while true do
			local elapsed = workspace:GetServerTimeNow() - modeAt
			if elapsed > Motion.RollWarn + Motion.RollTime then
				break
			end
			local center = Motion.roll(elapsed, turn)
			if elapsed > Motion.RollWarn then
				for player in people do
					local root = rootOf(player)
					if root and not hit[player] and root.Position.Y < height and flat(root.Position, center) < Motion.radius(height) + 1.5 then
						hit[player] = true
						push(player, root, center, 70, 60)
						event:FireClient(player, "Sound", "Bonk")
						toast(player, "BONK!", "berry")
					end
				end
			end
			task.wait(TICK)
		end
		for player in people do
			local root = rootOf(player)
			if root and not hit[player] and root.Position.Magnitude < Config.Meadow + 5 then
				pay(player, math.floor(Config.bestFood(stage).Coins * 4 * moneyRate(player)))
				toast(player, "Nice dodge! Bonus coins", "leaf")
			end
		end
		setMode("Idle")
	end,
}
local EVENT_STAGE = { { "Craving", 1 }, { "Burp", 2 }, { "Yawn", 3 }, { "Roll", 4 } }

local function eventLoop()
	local last = ""
	while true do
		task.wait(math.random(Config.EventPause[1], Config.EventPause[2]))
		local forced = workspace:GetAttribute("NextEvent") -- videóhoz és próbához (README)
		if mode == "Idle" and next(people) then
			local options = {}
			for _, option in EVENT_STAGE do
				if option[2] <= stage and option[1] ~= last then
					table.insert(options, option[1])
				end
			end
			local name = if EVENTS[forced] then forced else options[math.random(math.max(1, #options))] or "Craving"
			last = name
			EVENTS[name]()
		end
	end
end

-------------------------------------------------------------------------------
-- Kilövés és új hörcsög
-------------------------------------------------------------------------------

local function newPet(species: number, food: number, age: number)
	pet.species, pet.food, pet.age = species, food, age
	measure()
	Map.setGates(map, stage)
	Field.clean(stage, Motion.radius(height))
	Field.grow(stage, Motion.radius(height), headcount(), true)
	workspace:SetAttribute("Day", math.floor(pet.age) + 1)
	-- Aki egy most bezárt környéken áll, visszakerül a térre.
	for player in people do
		local root = rootOf(player)
		if root and Map.locked(map, root.Position, stage) then
			player.Character:PivotTo(map.spawn.CFrame + Vector3.new(math.random(-6, 6), 3.2, 0))
		end
	end
end

local function launch()
	setMode("Launch")
	workspace:SetAttribute("Hungry", false)
	event:FireAllClients("Card", { small = "UH OH...", title = "HE IS TOO BIG FOR EARTH!", text = "Look up!", style = "berry", time = Motion.Countdown })
	event:FireAllClients("Sound", "Countdown")
	task.wait(Motion.Countdown)
	event:FireAllClients("Sound", "Launch")
	task.wait(Motion.FlyTime)

	local coming = Config.species(pet.species + 1)
	for player in people do
		local helped = (fed[player.UserId] or 0) >= Config.LaunchBites
		if helped then
			Save.add(player, 0, 0, 1)
			local stars = Save.get(player).stars
			event:FireClient(player, "Card", { small = "HE ROLLED INTO SPACE ON DAY " .. math.floor(pet.age) + 1, title = "+1 STAR", text = "You now earn +" .. stars * Config.StarBonus * 100 .. "% coins forever. Here comes " .. coming.Name .. "!", style = "sun", time = 5 })
			if stars == 1 then
				Stats.step(player, 6)
			end
		else
			event:FireClient(player, "Card", { small = "HE ROLLED INTO SPACE!", title = "HERE COMES " .. string.upper(coming.Name), text = "Feed this one to earn a star!", style = "sun", time = 5 })
		end
	end
	-- A zsákokban maradt étel árát kifizetjük, így az új hörcsög tényleg kicsiről indul.
	for player, person in people do
		if #person.bag > 0 then
			local coins = 0
			for _, kind in person.bag do
				local food = Config.food(kind)
				coins += (if food then food.Coins else Config.bestFood(stage).Coins * Config.GoldenNut) * moneyRate(player)
			end
			person.bag = {}
			restack(player, person)
			player:SetAttribute("Bag", 0)
			pay(player, math.floor(coins))
		end
	end
	table.clear(fed)
	lastFed = os.clock()
	setMode("Arrive")
	newPet(pet.species + 1, 0, 0)
	event:FireAllClients("Sound", "Star")
	for player in people do
		local session = Save.get(player)
		if session and session.ready then -- betöltés közben menteni megduplázhatná a vagyonát
			task.spawn(Save.write, player, table.clone(pet))
		end
	end
	task.wait(Motion.ArriveTime)
	setMode("Idle")
end

-------------------------------------------------------------------------------
-- Játékosok
-------------------------------------------------------------------------------

local function onCharacter(player: Player, character)
	character:WaitForChild("HumanoidRootPart", 10)
	character:WaitForChild("Humanoid", 10)
	local person = people[player]
	if person and player.Character == character then
		applySpeed(player)
		person.stack = {}
		dress(player, person)
	end
end

local function onPlayer(player: Player)
	if people[player] then
		return
	end
	local person = { bag = {}, stack = {}, helperAt = os.clock(), fedAt = -999, earned = 0 }
	people[player] = person
	player:SetAttribute("Bag", 0)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
	Stats.step(player, 1)
	local saved = Save.load(player)
	if people[player] ~= person then
		return
	end
	applySpeed(player)
	dress(player, person)
	-- Ha egyedül van, onnan folytatja, ahol legutóbb a hörcsöge tartott. Másokhoz belépve az ő hörcsögük marad.
	if saved and headcount() == 1 and mode == "Idle" and (saved.species > pet.species or saved.species == pet.species and saved.food > pet.food) then
		newPet(math.max(1, math.floor(saved.species)), math.clamp(saved.food, 0, FULL - 1), math.max(0, saved.age))
		if saved.food > 0 then
			toast(player, "Welcome back! He missed you", "leaf")
		end
		Save.own(player)
	elseif headcount() == 1 and pet.species == (if saved then saved.species else 1) and pet.food == (if saved then saved.food else 0) then
		Save.own(player) -- pont ott tart, ahol az övé: új játékos új hörcsöggel, vagy visszatért a még élő szerverre
	end
	player:SetAttribute("Loaded", true) -- a botok ebből tudják, hogy már lehet vásárolni
end

event.OnServerEvent:Connect(function(player, kind, id)
	if kind ~= "Buy" or not people[player] then
		return
	end
	for _, upgrade in Config.Upgrades do
		if upgrade.Id == id then
			local result, price = Save.buy(player, upgrade)
			if result == "bought" then
				if not people[player].stepBought then
					people[player].stepBought = true
					Stats.step(player, 4)
				end
				Stats.spent(player, upgrade.Name, price, Save.get(player).coins)
				event:FireClient(player, "Sound", "Buy")
				if id == "bag" then
					dress(player, people[player])
				elseif id == "speed" then
					applySpeed(player)
				end
			elseif result == "loading" then
				toast(player, "Still loading your save...", "sky")
			elseif result == "poor" then
				toast(player, "Not enough coins yet", "berry")
			end
		end
	end
end)

-------------------------------------------------------------------------------
-- Főciklus: felszedés, etetés, segítők
-------------------------------------------------------------------------------

local function pickUp(player: Player, person, root, capacity: number)
	local x, z, reach = root.Position.X, root.Position.Z, Config.effect("magnet", Save.level(player, "magnet"))
	local limit, found = reach * reach, nil
	for index = #Field.items, 1, -1 do
		local item = Field.items[index]
		local dx, dz = item.x - x, item.z - z
		if dx * dx + dz * dz < limit then
			table.insert(person.bag, Field.take(index))
			found = person.bag[#person.bag]
			if #person.bag >= capacity then
				break
			end
		end
	end
	if found then
		restack(player, person)
		event:FireClient(player, "Pick", { kind = found })
		if not person.stepPicked then
			person.stepPicked = true
			Stats.step(player, 2)
		end
	end
end

local function step()
	local now, radius = os.clock(), Motion.radius(height)
	local solid = map.hull.CanCollide
	local eats = solid and mode ~= "Arrive"
	for player, person in people do
		local root = rootOf(player)
		if root then
			local far = flat(root.Position, Vector3.new(0, 0, 0))
			-- Ha ránőtt vagy ráesett valakire, óvatosan kitesszük mellé.
			if solid and far < radius - 0.7 and root.Position.Y < height * 0.8 + 1 then
				local spot = outward(root.Position, Vector3.new(0, 0, 0)) * (radius + 3)
				player.Character:PivotTo(CFrame.new(spot.X, 3.2, spot.Z))
			end
			local capacity = Config.effect("bag", Save.level(player, "bag"))
			if #person.bag < capacity then
				pickUp(player, person, root, capacity)
			end
			if eats and #person.bag > 0 and far < radius + Config.MouthReach then
				local kinds = {}
				for _ = 1, math.min(#person.bag, math.ceil(capacity / 12)) do
					table.insert(kinds, table.remove(person.bag))
				end
				restack(player, person)
				bite(player, person, kinds, false)
			end
		end
		local helpers = Save.level(player, "helper")
		if helpers > 0 and eats and now - person.helperAt > Config.HelperPause then
			person.helperAt = now
			local kinds = {}
			for _ = 1, helpers do
				table.insert(kinds, Config.bestFood(stage).Id)
			end
			bite(player, person, kinds, true)
		end
	end
end

-- Videóhoz és próbához: Play előtt beállítható kezdőméret és fajta (lásd README).
measure()
do
	local wantedStage = math.clamp(workspace:GetAttribute("StartStage") or 1, 1, #Config.Stages)
	newPet(math.max(1, workspace:GetAttribute("StartSpecies") or 1), thresholds[wantedStage], (workspace:GetAttribute("StartDay") or 1) - 1)
end
setMode("Idle")
workspace:SetAttribute("Hungry", false)

Save.start(function()
	return table.clone(pet)
end)
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	local person = people[player]
	people[player] = nil
	if person then
		Stats.earned(player, person.earned, player:GetAttribute("Coins") or 0)
	end
end)
task.spawn(eventLoop)

local ticks = 0
while true do
	task.wait(TICK)
	ticks += 1
	step()
	if mode == "Idle" and pet.food >= FULL then
		task.spawn(launch)
	end
	if ticks % 5 == 0 then
		Field.clean(stage, Motion.radius(height))
		Field.grow(stage, Motion.radius(height), headcount())
		if next(people) and mode ~= "Launch" then
			pet.age += 5 * TICK / Config.DayLength
			workspace:SetAttribute("Day", math.floor(pet.age) + 1)
		end
		if not next(people) then
			lastFed = os.clock()
		elseif mode == "Idle" and os.clock() - lastFed > Config.HungryAfter and workspace:GetAttribute("Hungry") ~= true then
			workspace:SetAttribute("Hungry", true)
			toast(nil, "He is HUNGRY! Snacks count double", "berry")
			event:FireAllClients("Sound", "Hungry")
		end
	end
	if ticks % 600 == 0 then
		for player, person in people do
			Stats.earned(player, person.earned, player:GetAttribute("Coins") or 0)
			person.earned = 0
		end
	end
end
