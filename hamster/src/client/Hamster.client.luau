--!nonstrict
-- A hörcsög látványa: a szerver csak a méretét és a hangulatát küldi, a mozgást itt rajzoljuk,
-- így minden gépen folyamatos. Itt repülnek az ételek a szájába, és itt futnak a kis segítők is.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FoodLook = require(Shared:WaitForChild("FoodLook"))
local Motion = require(Shared:WaitForChild("Motion"))
local Rig = require(Shared:WaitForChild("Rig"))
local Shapes = require(Shared:WaitForChild("Shapes"))
local event = ReplicatedStorage:WaitForChild("HamsterEvent")

local me = Players.LocalPlayer
local map = workspace:WaitForChild("Map", 60)
local view = Instance.new("Folder")
view.Name = "HamsterView"
view.Parent = map

local TAU = math.pi * 2
local rig, shownSpecies = nil, nil
local height = 2.4 -- a kirajzolt magasság: finoman követi a valódit
local yaw = math.pi
local bounce, bounceSpeed = 0, 0 -- rugózás: minden falattól összenyomódik egy kicsit
local mouth, cheeks = 0, 0
local chewUntil, blinkAt = 0, 0
local rolled, lastSpot = 0, Vector3.new(0, 0, 0)
local flying = {}

local function rootOf(player: Player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-------------------------------------------------------------------------------
-- Névtábla és gondolatbuborék a feje fölött
-------------------------------------------------------------------------------

local anchor = Shapes.deco(view, "TagAnchor", Vector3.new(0.2, 0.2, 0.2), Vector3.new(0, 5, 0), Color3.fromRGB(255, 255, 255))
anchor.Transparency = 1
local tag = Instance.new("BillboardGui")
tag.Size = UDim2.new(0, 260, 0, 70)
tag.AlwaysOnTop = true
tag.MaxDistance = 260
tag.Parent = anchor
local tagText = Instance.new("TextLabel")
tagText.Name = "Text"
tagText.Size = UDim2.new(1, 0, 1, 0)
tagText.BackgroundTransparency = 1
tagText.Font = Enum.Font.FredokaOne
tagText.TextSize = 26
tagText.TextColor3 = Color3.fromRGB(255, 255, 255)
tagText.Parent = tag
local tagStroke = Instance.new("UIStroke")
tagStroke.Color = Config.Colors.ink
tagStroke.Thickness = 3
tagStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
tagStroke.Parent = tagText

local bubble, bubbleKind = nil, nil

local function particles(parent: Instance, name: string, rate: number, color: Color3, size: number, speed: number, texture: string?)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	if texture then
		emitter.Texture = texture
	end
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(size, 0)
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Rate = rate
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 0.5
	emitter.Parent = parent
	return emitter
end

local function rebuild(species: string)
	if rig then
		rig.model:Destroy()
	end
	shownSpecies = species
	rig = Rig.new(species, view)
	rig.crumbs = particles(rig.named.Mouth, "Crumbs", 0, Color3.fromRGB(255, 224, 150), 0.6, 9)
	rig.smoke = particles(rig.named.Body, "Smoke", 0, Color3.fromRGB(255, 255, 255), 9, 14, "rbxasset://textures/particles/smoke_main.dds")
	if rig.palette.sparkle then
		particles(rig.named.Body, "Sparkle", 14, rig.palette.sparkle, 0.9, 3)
	end
end

-------------------------------------------------------------------------------
-- Repülő ételek
-------------------------------------------------------------------------------

local function mouthSpot(): Vector3
	return (CFrame.new(0, 0, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, height * 0.56, -height * 0.42)).Position
end

event.OnClientEvent:Connect(function(kind, data)
	if kind == "Fed" then
		chewUntil = os.clock() + 1.1
		for index = 1, math.min(data.count, 3) do
			local start
			for _, player in Players:GetPlayers() do
				local root = player.UserId == data.who and rootOf(player)
				if root then
					start = root.Position + Vector3.new(0, 3 + index * 0.5, 0)
				end
			end
			if start and #flying < 40 then
				local scale = math.clamp(height / 9, 0.8, 3.5)
				table.insert(flying, { food = FoodLook.build(data.kind, CFrame.new(start), scale, view), from = start, at = os.clock() + (index - 1) * 0.07, spin = math.random() * 6 })
			end
		end
	end
end)

local function moveFood(now: number)
	local target = mouthSpot()
	for index = #flying, 1, -1 do
		local item = flying[index]
		local share = (now - item.at) / 0.45
		if share >= 1 then
			item.food.model:Destroy()
			table.remove(flying, index)
			bounceSpeed -= 1.6
			rig.crumbs:Emit(4)
		elseif share > 0 then
			local spot = item.from + (target - item.from) * share + Vector3.new(0, math.sin(share * math.pi) * (3 + height * 0.25), 0)
			FoodLook.move(item.food, CFrame.new(spot) * CFrame.Angles(share * 6, item.spin, 0))
		end
	end
end

-------------------------------------------------------------------------------
-- Látványos pillanatok: konfetti, lökéshullám, por
-------------------------------------------------------------------------------

local party = Shapes.deco(view, "Party", Vector3.new(1, 1, 1), Vector3.new(0, 3, 0), Color3.fromRGB(255, 255, 255))
party.Transparency = 1
local confetti = {}
for index, color in { Config.Colors.berry, Config.Colors.sun, Config.Colors.sky, Config.Colors.leaf } do
	local emitter = particles(party, "Confetti", 0, color, 1.1, 60)
	emitter.Lifetime = NumberRange.new(1.4, 2.6)
	emitter.Acceleration = Vector3.new(0, -34, 0)
	emitter.LightEmission = 0.2
	confetti[index] = emitter
end
local dust = particles(party, "Dust", 0, Color3.fromRGB(255, 244, 220), 5, 16, "rbxasset://textures/particles/smoke_main.dds")
dust.LightEmission = 0.1

local waves = {}
local function shockwave(color: Color3, reach: number)
	local part = Shapes.rod(view, "Wave", "y", 0.3, 1, Vector3.new(0, 0.5, 0), color, Enum.Material.Neon)
	table.insert(waves, { part = part, at = os.clock(), reach = reach })
end

local function moveWaves(now: number)
	for index = #waves, 1, -1 do
		local wave = waves[index]
		local share = (now - wave.at) / 0.8
		if share >= 1 then
			wave.part:Destroy()
			table.remove(waves, index)
		else
			local across = wave.reach * 2 * math.sqrt(share)
			wave.part.Size = Vector3.new(0.3, across, across)
			wave.part.Transparency = 0.45 + 0.55 * share
		end
	end
end

local function celebrate(count: number)
	party.CFrame = CFrame.new(0, height * 0.8 + 2, 0)
	for _, emitter in confetti do
		emitter:Emit(count)
	end
end

local lastStage = workspace:GetAttribute("Stage") or 1
workspace:GetAttributeChangedSignal("Stage"):Connect(function()
	local stage = workspace:GetAttribute("Stage") or 1
	if stage > lastStage then
		celebrate(28)
		shockwave(Config.Colors.sun, 34)
		bounceSpeed = 4
	end
	lastStage = stage
end)

local blown, landed = 0, 0 -- melyik eseménynél volt már hullám
local function flourish(mode: string, elapsed: number, spot: Vector3)
	local started = workspace:GetAttribute("ModeAt") or 0
	if (mode == "Burp" or mode == "Yawn") and elapsed > Motion.BlowAt and blown ~= started then
		blown = started
		shockwave(if mode == "Burp" then Config.Colors.leaf else Config.Colors.sky, Motion.radius(height) + 24)
	elseif mode == "Arrive" and elapsed > 0.9 and landed ~= started then
		landed = started
		celebrate(20)
		shockwave(Config.Colors.sun, 24)
	end
	local rolling = mode == "Roll" and elapsed > Motion.RollWarn
	dust.Rate = if rolling then 40 else 0
	if rolling then
		party.CFrame = CFrame.new(spot.X, 1, spot.Z)
	end
end

-- A közeli ételek lebegnek és forognak. Csak ezen a gépen mozognak, a szerver nem tud róla.
local foodFolder = map:WaitForChild("Foods", 60)
local known, floating = {}, {} -- modell -> { pieces, center, phase }; a known minden eddig látottat megjegyez
local function refreshFloating()
	local root = rootOf(me)
	local here = if root then root.Position else Vector3.new(0, 0, 0)
	local kept, count = {}, 0
	for model in table.clone(known) do
		if not model.Parent then
			known[model] = nil
		end
	end
	for _, model in foodFolder:GetChildren() do
		local parts = model:GetChildren()
		local center = model:GetAttribute("At")
		if count < 26 and center and (center - here).Magnitude < 50 then
			local item = known[model]
			if not item then
				item = { pieces = {}, center = center, phase = math.random() * 6 }
				for index, part in parts do
					item.pieces[index] = { part = part, offset = CFrame.new(-center) * part.CFrame }
				end
				known[model] = item
			end
			kept[model] = item
			count += 1
		end
	end
	floating = kept
end
task.spawn(function()
	while true do
		refreshFloating()
		task.wait(0.4)
	end
end)

local function moveFloating(now: number)
	for model, item in floating do
		if model.Parent then
			FoodLook.move(item, CFrame.new(item.center + Vector3.new(0, 0.3 + math.sin(now * 3 + item.phase) * 0.3, 0)) * CFrame.Angles(0, now * 1.6 + item.phase, 0))
		end
	end
end

-------------------------------------------------------------------------------
-- Kis segítők: a gazdájuk mögött futnak
-------------------------------------------------------------------------------

local helpers = {} -- player -> { rig, spot, yaw }[]

local function moveHelpers(now: number, dt: number)
	for player, list in helpers do
		if not player.Parent then
			for _, helper in list do
				helper.rig.model:Destroy()
			end
			helpers[player] = nil
		end
	end
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local list = helpers[player] or {}
		helpers[player] = list
		local wanted = math.min(3, player:GetAttribute("Level_helper") or 0)
		if root then
			for index = #list + 1, wanted do
				local kinds = { "classic", "berry", "golden" }
				list[index] = { rig = Rig.new(kinds[index], view, true), spot = root.Position, yaw = 0 }
			end
			for index, helper in list do
				local goal = (root.CFrame * CFrame.new((index - 2) * 2.6, 0, 4.5)).Position
				local away = Vector3.new(goal.X - helper.spot.X, 0, goal.Z - helper.spot.Z)
				local hop = 0
				if away.Magnitude > 60 then
					helper.spot = goal
				elseif away.Magnitude > 0.6 then
					helper.spot += away * math.min(1, dt * 5)
					helper.yaw = math.atan2(-away.X, -away.Z)
					hop = math.abs(math.sin(now * 13 + index)) * 0.5
				end
				Rig.pose(helper.rig, CFrame.new(helper.spot.X, hop, helper.spot.Z) * CFrame.Angles(0, helper.yaw, 0), 1.7, { wide = 1, tall = 1, mouth = 0, eyes = 1, cheeks = 0, wave = 0, brow = 0 })
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Minden képkocka
-------------------------------------------------------------------------------

local function near(value: number, goal: number, share: number): number
	return value + (goal - value) * math.min(1, share)
end

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	local species = Config.species(workspace:GetAttribute("Species") or 1)
	local mode = workspace:GetAttribute("Mode") or "Idle"
	local elapsed = workspace:GetServerTimeNow() - (workspace:GetAttribute("ModeAt") or 0)
	local goal = workspace:GetAttribute("Height") or 2.4
	if species.Id ~= shownSpecies then
		rebuild(species.Id)
		height = goal
	end
	if rig.palette.rainbow then
		Rig.rainbow(rig, now)
	end
	height = near(height, goal, dt * 5)

	-- rugó
	local small = math.min(dt, 1 / 30) -- akadozó gépen se szálljon el
	bounceSpeed = math.clamp(bounceSpeed + (-bounce * 130 - bounceSpeed * 9) * small, -4, 4)
	bounce = math.clamp(bounce + bounceSpeed * small, -0.22, 0.22)

	-- alapjárat: szuszog, pislog, rágcsál, felénk fordul
	local hungry = workspace:GetAttribute("Hungry") == true
	local tall = 1 + math.sin(now * 2.2) * 0.015 + bounce
	local open, puff, wave, eyes = 0, 0, 0, 1
	local brow = if hungry then -1 elseif #flying > 0 then 1 else math.sin(now * 0.9) * 0.3
	if now > blinkAt then
		eyes = 0.08
		if now > blinkAt + 0.13 then
			blinkAt = now + 1.5 + math.random() * 3
		end
	end
	if #flying > 0 then
		open = 1
	elseif now < chewUntil then
		open = 0.25 + 0.25 * math.sin(now * 22)
		puff = 0.7 + 0.3 * math.sin(now * 22)
		wave = math.sin(now * 16)
	elseif hungry then
		open = 0.5 + 0.3 * math.sin(now * 5)
		wave = math.sin(now * 9)
	end

	local base = CFrame.new(0, 0, 0)
	local myRoot = rootOf(me)
	local wantedYaw = yaw
	if myRoot then
		wantedYaw = math.atan2(-myRoot.Position.X, -myRoot.Position.Z)
	end
	local spin = 0
	rig.smoke.Rate = 0
	if mode == "Burp" then
		local before = elapsed < Motion.BlowAt
		tall = tall + (if before then elapsed * 0.1 else 0)
		puff = if before then 1 else 0
		open = if before then 0 elseif elapsed < 2.3 then 1 else 0
		eyes = 0.3
		if not before and elapsed < 2.3 then
			base = CFrame.new(math.sin(now * 60) * height * 0.01, 0, 0)
		end
	elseif mode == "Yawn" then
		open = math.clamp(math.sin(elapsed / Motion.BlowTime * math.pi) * 1.8, 0, 1.5)
		eyes = 0.1
		tall += 0.08 * math.min(1, open)
		wave = 1.5
	elseif mode == "Roll" then
		local spot = Motion.roll(elapsed, workspace:GetAttribute("Turn") or 0)
		local moved = spot - lastSpot
		if elapsed < Motion.RollWarn then
			rolled = 0
			base = CFrame.Angles(0, 0, math.sin(now * 14) * 0.12)
		elseif moved.Magnitude > 0.001 then
			rolled += moved.Magnitude / (height * 0.43)
			wantedYaw = math.atan2(-moved.X, -moved.Z)
			yaw = wantedYaw
		end
		base = CFrame.new(spot) * base
		lastSpot = spot
		spin = -rolled
		eyes = if elapsed < Motion.RollWarn then 1 else 0.1
		if elapsed > Motion.RollWarn + Motion.RollTime - 0.4 then
			spin = 0
		end
	elseif mode == "Launch" then
		local fly = Motion.fly(elapsed)
		local shake = math.min(1, elapsed / Motion.Countdown) * height * 0.02
		base = CFrame.new(math.sin(now * 50) * shake, fly, math.cos(now * 43) * shake)
		spin = math.max(0, elapsed - Motion.Countdown) ^ 2 * 0.9
		open = 1
		wave = math.sin(now * 20) * 2
		rig.smoke.Rate = if elapsed > Motion.Countdown * 0.5 then 60 else 0
	elseif mode == "Arrive" then
		local fall = math.max(0, 1 - elapsed / 0.9)
		base = CFrame.new(0, fall * fall * 60, 0)
		open = 1
		wave = math.sin(now * 20) * 2
		if fall == 0 and elapsed < 1.1 then
			bounce = -0.2
		end
	end
	local difference = (wantedYaw - yaw + math.pi) % TAU - math.pi
	yaw += difference * math.min(1, dt * 3)
	mouth = near(mouth, open, dt * 16)
	cheeks = near(cheeks, puff, dt * 14)

	-- a gurulás a test közepe körül forgat
	local middle = CFrame.new(0, height * 0.43, 0)
	local frame = base * CFrame.Angles(0, yaw, 0) * middle * CFrame.Angles(spin, 0, 0) * CFrame.new(0, -height * 0.43, 0)
	Rig.pose(rig, frame, height, { wide = 1 - (tall - 1) * 0.6, tall = tall, mouth = mouth, eyes = eyes, cheeks = cheeks, wave = wave, brow = brow })

	-- tábla és buborék
	local top = base.Position + Vector3.new(0, height * 1.12 + 2, 0)
	anchor.CFrame = CFrame.new(top)
	tagText.Text = "DAY " .. (workspace:GetAttribute("Day") or 1) .. "\n" .. math.floor(goal + 0.5) .. " FT TALL"
	tag.Enabled = workspace:GetAttribute("HideTag") ~= true
	local craving = workspace:GetAttribute("Craving")
	if craving ~= bubbleKind then
		if bubble then
			bubble.food.model:Destroy()
			bubble.cloud:Destroy()
			bubble = nil
		end
		bubbleKind = craving
		if craving then
			local scale = math.clamp(height * 0.14, 0.9, 4)
			bubble = { scale = scale, food = FoodLook.build(craving, CFrame.new(top), scale, view), cloud = Shapes.egg(view, "Cloud", Vector3.new(3.6, 3.4, 0.4) * scale, top, Color3.fromRGB(255, 255, 255)) }
			bubble.cloud.Transparency = 0.15
		end
	end
	if bubble then
		local side = CFrame.new(base.Position) * CFrame.Angles(0, yaw, 0) * CFrame.new(-height * 0.55 - bubble.scale * 1.6, height * 1.05 + bubble.scale + math.sin(now * 3) * 0.2, 0)
		bubble.cloud.CFrame = side * CFrame.new(0, 0, 0.5 * bubble.scale)
		FoodLook.move(bubble.food, side)
	end

	flourish(mode, elapsed, base.Position)
	moveWaves(now)
	moveFloating(now)
	moveFood(now)
	moveHelpers(now, dt)
end)

-- A csillag az égen, ahol eltűnt.
workspace:GetAttributeChangedSignal("Mode"):Connect(function()
	if workspace:GetAttribute("Mode") == "Arrive" then
		local star = Shapes.egg(view, "SkyStar", Vector3.new(26, 26, 26), Vector3.new(0, 330, 0), Config.Colors.sun, Enum.Material.Neon)
		Debris:AddItem(star, 4)
	end
end)
