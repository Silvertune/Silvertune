--!nonstrict
-- A napok körforgása: szünet, szabályhirdetés, kör, eredmény.
-- Akit elvisznek, a toronyból nézi tovább, és a következő napon újra játszik.
--
-- Próbához és videózáshoz (Play előtt, a parancssorban):
--   workspace:SetAttribute("Rule", 2)        mindig ez a szabály jön (1-5), nil: véletlen
--   workspace:SetAttribute("FilmMode", true) eltünteti a feliratokat

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Map = require(script.Parent:WaitForChild("Map"))
local Rules = require(script.Parent:WaitForChild("Rules"))
local Figures = require(script.Parent:WaitForChild("Figures"))
local Save = require(script.Parent:WaitForChild("Save"))

local TICK = 0.1

local event = Instance.new("RemoteEvent")
event.Name = "TownEvent"
event.Parent = ReplicatedStorage

local map = Map.build(workspace)
local actors = Instance.new("Folder")
actors.Name = "Actors"
actors.Parent = map.folder

local people = {} -- játékosonként: { player, root, humanoid, alive, danger, streak, seat }
local seats = 0
local roundRunning = false

-------------------------------------------------------------------------------
-- Hangulat
-------------------------------------------------------------------------------

local function setClock(hour: number)
	local night = hour > 19
	Lighting.ClockTime = hour
	Lighting.Brightness = if night then 0.6 else 1.6
	Lighting.Ambient = if night then Color3.fromRGB(34, 34, 58) else Color3.fromRGB(74, 58, 78)
	Lighting.OutdoorAmbient = if night then Color3.fromRGB(44, 48, 84) else Color3.fromRGB(116, 92, 112)
	Lighting.ExposureCompensation = if night then -0.1 else -0.25
	Lighting.FogColor = if night then Color3.fromRGB(16, 16, 34) else Color3.fromRGB(150, 104, 122)
	Lighting.FogStart = if night then 40 else 70
	Lighting.FogEnd = if night then 190 else 330
end

local grade = Instance.new("ColorCorrectionEffect")
grade.Saturation = 0.08
grade.Contrast = 0.08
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
	person.player:SetAttribute("Alive", alive)
	person.player:SetAttribute("Danger", 0)
	person.player:SetAttribute("Smile", false)
	person.player:SetAttribute("Watched", false)
	person.player:SetAttribute("Goal", "")
end

local function onCharacter(person)
	local character = person.player.Character
	if character and character:WaitForChild("HumanoidRootPart", 10) then
		task.wait(0.2)
		if roundRunning then
			-- Menet közben érkezett vagy újraéledt: a toronyból nézi a kört.
			if person.alive then
				setAlive(person, false)
				person.streak = 0
				person.player:SetAttribute("Streak", 0)
			end
			place(person, map.gallerySpot(person.seat))
		else
			place(person, map.plazaSpot(person.seat))
		end
	end
end

local function addPlayer(player: Player)
	if people[player] then
		return
	end
	seats += 1
	local person = { player = player, root = nil, humanoid = nil, alive = false, danger = 0, streak = 0, seat = seats }
	people[player] = person
	player:SetAttribute("Streak", 0)
	setAlive(person, false)
	task.spawn(Save.load, player)
	player.CharacterAdded:Connect(function()
		onCharacter(person)
	end)
	if player.Character then
		task.spawn(onCharacter, person)
	end
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	people[player] = nil
end)
Save.start()
for _, player in Players:GetPlayers() do
	addPlayer(player)
end

event.OnServerEvent:Connect(function(player, kind, value)
	if kind == "Smile" and people[player] and people[player].alive and workspace:GetAttribute("CanSmile") then
		local energy = player:GetAttribute("SmileEnergy") or 1
		player:SetAttribute("Smile", value == true and energy > 0.15)
	end
end)

-------------------------------------------------------------------------------
-- Amit a szabályok használhatnak
-------------------------------------------------------------------------------

local ctx = { map = map, folder = actors, state = nil, allDone = false }

function ctx.living()
	local list = {}
	for _, person in people do
		if person.alive then
			if refresh(person) then
				table.insert(list, person)
			else
				setAlive(person, false)
				person.streak = 0
				person.player:SetAttribute("Streak", 0)
			end
		end
	end
	return list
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

function ctx.catch(person, reason: string)
	if not person.alive then
		return
	end
	setAlive(person, false)
	local streak = person.streak
	person.streak = 0
	person.player:SetAttribute("Streak", 0)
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
		if people[person.player] == person and roundRunning then
			place(person, map.gallerySpot(person.seat))
		elseif people[person.player] == person then
			place(person, map.plazaSpot(person.seat))
		end
	end)
end

function ctx.fill(person, dt: number, seconds: number, reason: string)
	if not person.alive then
		return
	end
	person.danger = math.min(1, person.danger + dt / seconds)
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
				Save.add(person.player, Config.LetterCoins)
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

local function nextRule()
	local forced = workspace:GetAttribute("Rule")
	if type(forced) == "number" and Rules[forced] then
		return Rules[forced]
	end
	-- Mind az öt sorra kerül, mielőtt bármelyik ismétlődne; az első nap mindig a legegyszerűbb.
	if #order == 0 then
		for index = 2, #Rules do
			table.insert(order, math.random(#order + 1), index)
		end
		table.insert(order, 1)
	end
	return Rules[table.remove(order)]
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

local function playDay()
	workspace:SetAttribute("Phase", "Break")
	workspace:SetAttribute("RuleTitle", "")
	map.setBoards("TOMORROW HAS A NEW RULE")
	countdown(Config.IntermissionTime)

	local rule = nextRule()
	setClock(rule.Clock)
	map.setBoards(rule.Title)
	workspace:SetAttribute("Phase", "Card")
	workspace:SetAttribute("RuleTitle", rule.Title)
	for _, person in people do
		setAlive(person, true)
		place(person, map.plazaSpot(person.seat))
	end
	roundRunning = true
	card("IN THIS TOWN, TODAY", rule.Title, rule.Hint, "rule", Config.CardTime)
	ctx.sound("Bell")
	countdown(Config.CardTime)

	ctx.allDone = false
	ctx.state = nil
	for _ = 1, Config.LetterCount do
		dropLetter()
	end
	workspace:SetAttribute("Phase", "Round")
	rule.start(ctx)

	local started, last, twisted = os.clock(), os.clock(), false
	while true do
		task.wait(TICK)
		local now = os.clock()
		local elapsed = now - started
		rule.step(ctx, math.min(now - last, 0.5))
		last = now
		collectLetters()
		workspace:SetAttribute("TimeLeft", math.max(0, math.ceil(rule.Duration - elapsed)))
		if not twisted and elapsed > rule.Duration * (rule.TwistAt or 0.45) then
			twisted = true
			card("THE RULE HAS CHANGED", rule.Twist, "", "danger", 3)
			ctx.sound("Twist")
			rule.twist(ctx)
		end
		if elapsed >= rule.Duration or #ctx.living() == 0 or ctx.allDone then
			break
		end
	end

	rule.finish(ctx)
	clearLetters()
	local survivors = 0
	for _, person in ctx.living() do
		survivors += 1
		person.streak += 1
		person.player:SetAttribute("Streak", person.streak)
		local coins = Config.SurviveCoins + Config.StreakCoins * math.min(person.streak - 1, 10)
		Save.add(person.player, coins, person.streak)
		card("DAY " .. person.streak, "YOU SURVIVED", "+" .. coins .. " coins", "good", Config.ResultTime - 1, person.player)
		ctx.sound("Good", person.player)
	end
	for _, person in people do
		if not person.alive then
			card("THE DAY IS OVER", if survivors == 1 then "1 SURVIVOR" else survivors .. " SURVIVORS", "You're back tomorrow.", "rule", Config.ResultTime - 1, person.player)
		end
		task.spawn(Save.write, person.player)
	end
	workspace:SetAttribute("Phase", "Result")
	workspace:SetAttribute("RuleTitle", "")
	task.wait(Config.ResultTime)
	roundRunning = false
	setClock(17.7)
	for _, person in people do
		setAlive(person, false)
		place(person, map.plazaSpot(person.seat))
	end
end

while true do
	if next(people) == nil then
		task.wait(1)
	else
		playDay()
	end
end
