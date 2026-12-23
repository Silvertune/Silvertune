--!nonstrict
-- A "színpad": minden, amit egy fejezet használhat (párbeszéd, célok, fények, ajtók,
-- üldözés, búvóhelyek). A fejezetek (Chapter1, Chapter2...) csak ezeket hívják sorban,
-- így egy új fejezet nagyrészt csak történet.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Story = require(Shared:WaitForChild("Story"))
local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local Companion = require(script.Parent:WaitForChild("Companion"))

local LAMP_COLOR = Color3.fromRGB(255, 220, 170)

local Stage = {}

function Stage.new(map, companion, storyEvent: RemoteEvent)
	local stage = {
		map = map,
		companion = companion,
		hunter = companion, -- aki üldöz; a 3. fejezetben Theo
		lines = Story.Common, -- az üldöző mondatai
		active = true, -- hamis lesz, amint a fejezetnek vége: a háttérben futó ciklusok ebből tudják
		hunting = false,
		checkpoint = map.spawn.Position, -- ide kerülsz, ha elkap
	}

	local connections: { RBXScriptConnection } = {}
	local extras = {} -- a fejezet közben létrehozott további szereplők
	local currentObjective = ""

	local function track(connection: RBXScriptConnection)
		table.insert(connections, connection)
	end
	stage.track = track

	---------------------------------------------------------------------------
	-- Szöveg, célok, hangok
	---------------------------------------------------------------------------

	-- Egy sor szöveg mindenkinek; megvárja, amíg el lehet olvasni.
	function stage.say(line)
		local duration = 1.5 + #line[2] * 0.05
		storyEvent:FireAllClients("Dialogue", { speaker = line[1], text = line[2], duration = duration })
		task.wait(duration + 0.3)
	end

	function stage.sayAll(lines)
		for _, line in lines do
			stage.say(line)
		end
	end

	-- Megjegyzés, ami nem állítja meg a történetet (egy játékosnak vagy mindenkinek).
	function stage.remark(line, player: Player?)
		local payload = { speaker = line[1], text = line[2], duration = 3.5 }
		if player then
			storyEvent:FireClient(player, "Dialogue", payload)
		else
			storyEvent:FireAllClients("Dialogue", payload)
		end
	end

	function stage.setObjective(text: string)
		currentObjective = text
		storyEvent:FireAllClients("Objective", text)
	end

	-- Rövid hang mindenkinél (a nevek a src/client/Audio.client.luau elején vannak).
	function stage.sound(name: string)
		storyEvent:FireAllClients("Sound", name)
	end

	function stage.effect(name: string)
		storyEvent:FireAllClients("Effect", name)
	end

	function stage.showNote(player: Player, text: string)
		storyEvent:FireClient(player, "Note", text)
	end

	-- Zenedoboz indítása / leállítása. tune: "lullaby", "full", "dark" vagy "" (csend).
	function stage.playTune(box: BasePart, tune: string)
		box:SetAttribute("Tune", tune)
	end

	---------------------------------------------------------------------------
	-- Tárgyak
	---------------------------------------------------------------------------

	local function getPrompt(part: Instance): ProximityPrompt
		return part:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	end
	stage.getPrompt = getPrompt

	-- Megvárja, amíg valaki használja a tárgyat, és visszaadja, hogy ki volt az.
	function stage.waitForUse(part: Instance, actionText: string?): Player
		local prompt = getPrompt(part)
		if actionText then
			prompt.ActionText = actionText
		end
		prompt.Enabled = true
		local player = prompt.Triggered:Wait()
		prompt.Enabled = false
		return player
	end

	-- Megvárja, amíg az összes tárgyat összeszedik; közben számolja a célkiírásban.
	function stage.collectAll(items, objectiveFormat: string)
		local total = #items
		local count = 0
		local finished = Instance.new("BindableEvent")
		stage.setObjective(string.format(objectiveFormat, count, total))

		for _, item in items do
			local prompt = getPrompt(item)
			prompt.Enabled = true
			prompt.Triggered:Once(function()
				count += 1
				stage.sound("Pickup")
				item:Destroy()
				stage.setObjective(string.format(objectiveFormat, count, total))
				if count >= total then
					finished:Fire()
				end
			end)
		end

		finished.Event:Wait()
		finished:Destroy()
	end

	-- Eltüntet vagy visszahoz egy tárgyat a díszeivel együtt. Az eredeti átlátszóságot
	-- megjegyzi, hogy a láthatatlan ütköződobozok visszahozáskor is láthatatlanok maradjanak.
	local function setShown(part: BasePart, shown: boolean)
		local original = part:GetAttribute("ShownTransparency")
		if not original then
			original = part.Transparency
			part:SetAttribute("ShownTransparency", original)
		end
		part.Transparency = if shown then original else 1
	end

	-- Ajtó "kinyitása": eltűnik a kilinccsel együtt, és át lehet menni rajta.
	local function setDoor(door: BasePart, open: boolean)
		door.CanCollide = not open
		door.CanQuery = not open
		setShown(door, not open)
		for _, child in door:GetDescendants() do
			if child:IsA("BasePart") then
				setShown(child, not open)
			end
		end
	end

	function stage.openDoor(door: BasePart)
		setDoor(door, true)
		stage.sound("Door")
	end

	-- Tárgy eltüntetése / visszahozása a rajta lévő díszekkel együtt.
	function stage.setVisible(part: BasePart, visible: boolean)
		setDoor(part, not visible)
	end

	function stage.closeDoor(door: BasePart)
		setDoor(door, false)
	end

	-- Egy bútor elcsúsztatása a rajta lévő díszekkel együtt (titkos ajtó).
	function stage.slide(part: BasePart, offset: Vector3, seconds: number)
		local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine)
		TweenService:Create(part, info, { Position = part.Position + offset }):Play()
		for _, child in part:GetDescendants() do
			if child:IsA("BasePart") then
				TweenService:Create(child, info, { Position = child.Position + offset }):Play()
			end
		end
		task.wait(seconds)
	end

	-- További szereplő; a fejezet végén magától törlődik.
	function stage.addCharacter(look, start: CFrame)
		local character = Companion.new(start, map.folder, look)
		table.insert(extras, character)
		return character
	end

	-- Mostantól ez a szereplő üldöz, ezekkel a mondatokkal.
	function stage.setHunter(character, lines)
		stage.hunter = character
		stage.lines = lines
		workspace:SetAttribute("Hunter", character.model.Name)
	end

	---------------------------------------------------------------------------
	-- Fények
	---------------------------------------------------------------------------

	for _, lamp in map.lamps do
		lamp.light:SetAttribute("BaseBrightness", lamp.light.Brightness)
	end

	function stage.flicker(lamp, times: number)
		task.spawn(function()
			for _ = 1, times do
				lamp.light.Enabled = false
				task.wait(0.08 + math.random() * 0.15)
				lamp.light.Enabled = true
				task.wait(0.05 + math.random() * 0.2)
			end
		end)
	end

	local function colorGrade(saturation: number, contrast: number, tint: Color3)
		local effect = Lighting:FindFirstChild("StoryColor")
		if not effect then
			effect = Instance.new("ColorCorrectionEffect")
			effect.Name = "StoryColor"
			effect.Parent = Lighting
		end
		effect.Saturation = saturation
		effect.Contrast = contrast
		effect.TintColor = tint
	end

	local function setLamps(factor: number, light: Color3, shade: Color3)
		for _, lamp in map.lamps do
			lamp.light.Brightness = lamp.light:GetAttribute("BaseBrightness") * factor
			lamp.light.Color = light
			lamp.part.Color = shade
		end
	end

	-- Lágy ragyogás a lámpák, lángok és izzó szemek körül.
	local bloom = Lighting:FindFirstChild("StoryBloom")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name = "StoryBloom"
		bloom.Intensity = 0.35
		bloom.Size = 20
		bloom.Threshold = 1.4
		bloom.Parent = Lighting
	end

	-- Az ablakokban látszó ég és a rajtuk beszűrődő fény.
	local function setWindows(brightness: number, light: Color3, sky: Color3, horizon: Color3, isNight: boolean)
		for _, window in map.windows do
			window.light.Brightness = brightness
			window.light.Color = light
			window.panes[1].Color = sky
			window.panes[2].Color = horizon
			for _, part in window.night do
				part.Transparency = if isNight then 0 else 1
			end
		end
	end

	-- Hangulatok: "cozy" (meleg), "night" (kék félhomály), "dark" (üldözés), "dawn" (hajnal).
	function stage.setLighting(mood: string)
		Lighting.ClockTime = 0
		Lighting.Brightness = 1
		Lighting.FogColor = Color3.fromRGB(0, 0, 0)
		if mood == "cozy" then
			colorGrade(0.1, 0.05, Color3.fromRGB(255, 244, 238))
			Lighting.Ambient = Color3.fromRGB(42, 36, 44)
			Lighting.OutdoorAmbient = Color3.fromRGB(30, 30, 45)
			Lighting.ExposureCompensation = -0.4
			Lighting.FogStart = 0
			Lighting.FogEnd = 100000
			setLamps(1, LAMP_COLOR, LAMP_COLOR)
			setWindows(0.25, Color3.fromRGB(140, 165, 255), Color3.fromRGB(26, 32, 70), Color3.fromRGB(58, 58, 112), true)
		elseif mood == "dawn" then
			colorGrade(0.15, 0.05, Color3.fromRGB(255, 236, 220))
			Lighting.ClockTime = 6.4
			Lighting.Ambient = Color3.fromRGB(70, 58, 62)
			Lighting.OutdoorAmbient = Color3.fromRGB(130, 105, 110)
			Lighting.ExposureCompensation = -0.2
			Lighting.FogStart = 0
			Lighting.FogEnd = 100000
			setLamps(0.5, LAMP_COLOR, LAMP_COLOR)
			setWindows(1.2, Color3.fromRGB(255, 190, 160), Color3.fromRGB(150, 170, 225), Color3.fromRGB(255, 180, 165), false)
		elseif mood == "night" then
			colorGrade(-0.25, 0.1, Color3.fromRGB(205, 218, 255))
			Lighting.Ambient = Color3.fromRGB(12, 13, 24)
			Lighting.OutdoorAmbient = Color3.fromRGB(6, 7, 14)
			Lighting.ExposureCompensation = -0.8
			Lighting.FogStart = 14
			Lighting.FogEnd = 65
			setLamps(0.2, Color3.fromRGB(130, 150, 230), Color3.fromRGB(50, 55, 90))
			setWindows(0.4, Color3.fromRGB(140, 165, 255), Color3.fromRGB(26, 32, 70), Color3.fromRGB(58, 58, 112), true)
		else
			colorGrade(-0.45, 0.15, Color3.fromRGB(205, 215, 255))
			Lighting.Ambient = Color3.fromRGB(4, 4, 8)
			Lighting.OutdoorAmbient = Color3.fromRGB(2, 2, 5)
			Lighting.ExposureCompensation = -1.1
			Lighting.FogStart = 8
			Lighting.FogEnd = 45
			setLamps(0.11, Color3.fromRGB(255, 70, 90), Color3.fromRGB(120, 30, 45))
			setWindows(0.2, Color3.fromRGB(140, 165, 255), Color3.fromRGB(26, 32, 70), Color3.fromRGB(58, 58, 112), true)
		end
	end

	-- Zseblámpa-szerű fény a játékosoknál, amíg sötét van.
	local lightsGiven = false

	local function giveLight(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and not root:FindFirstChild("HuntLight") then
			local light = Instance.new("PointLight")
			light.Name = "HuntLight"
			light.Range = 14
			light.Brightness = 0.6
			light.Color = Color3.fromRGB(230, 235, 255)
			light.Parent = root
		end
	end

	function stage.setPlayerLights(on: boolean)
		lightsGiven = on
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				if on then
					giveLight(character)
				else
					local light = character:FindFirstChild("HuntLight", true)
					if light then
						light:Destroy()
					end
				end
			end
		end
	end

	---------------------------------------------------------------------------
	-- Játékosok
	---------------------------------------------------------------------------

	local occupants: { [any]: Player } = {} -- melyik búvóhelyen ki van

	-- Kijön a búvóhelyről (ha bent van).
	local function leaveHiding(player: Player)
		for spot, occupant in occupants do
			if occupant == player then
				occupants[spot] = nil
				getPrompt(spot.part).Enabled = stage.hunting
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if character and root then
					character:PivotTo(spot.outside)
					root.Anchored = false
				end
			end
		end
		player:SetAttribute("HiddenIn", "")
	end

	-- Mindenkit egy pont köré tesz, egymás mellé.
	function stage.gatherPlayers(position: Vector3)
		local players = Players:GetPlayers()
		for index, player in players do
			leaveHiding(player)
			local offset = (index - (#players + 1) / 2) * 2.4
			if player.Character then
				player.Character:PivotTo(CFrame.new(position + Vector3.new(offset, 4, 0)))
			end
		end
	end

	-- Ezüst plüss a lábtörlőn mindenkinek, a saját nevével.
	function stage.giveNamePlushies()
		local players = Players:GetPlayers()
		for index, player in players do
			local offset = (index - (#players + 1) / 2) * 2.4
			local plush = MapBuilder.plushie(map.folder, Vector3.new(offset, 1, 26.5), Color3.fromRGB(226, 228, 242), -1)
			MapBuilder.nameTag(plush, player.DisplayName)
		end
	end

	local function setupCharacter(player: Player, character: Model)
		-- Új karakter sosem lehet elbújva: ha közben újraéledt, a helye felszabadul.
		leaveHiding(player)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.WalkSpeed = Config.PlayerWalkSpeed
		end
		if lightsGiven then
			giveLight(character)
		end
	end

	local function setupPlayer(player: Player)
		player.CameraMode = if Config.FirstPerson then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
		player:SetAttribute("SafeUntil", 0)
		player:SetAttribute("HiddenIn", "")
		track(player.CharacterAdded:Connect(function(character)
			setupCharacter(player, character)
		end))
		if player.Character then
			setupCharacter(player, player.Character)
		end
		-- Aki később csatlakozik, az is lássa az aktuális célt.
		if currentObjective ~= "" then
			storyEvent:FireClient(player, "Objective", currentObjective)
		end
	end

	-- A fejezet eleje: megvárja az első játékost, és kiírja a fejezet címét.
	function stage.begin(number: number, title: string, mood: string?)
		stage.setLighting(mood or "cozy")
		workspace:SetAttribute("Hunter", companion.model.Name)
		workspace:SetAttribute("Hunting", false)

		track(Players.PlayerAdded:Connect(setupPlayer))
		track(Players.PlayerRemoving:Connect(leaveHiding))
		for _, player in Players:GetPlayers() do
			task.spawn(setupPlayer, player)
		end

		while true do
			local first = Players:GetPlayers()[1]
			if first and first.Character then
				break
			end
			task.wait(0.2)
		end
		task.wait(1)
		storyEvent:FireAllClients("Title", { Title = "Chapter " .. number, Subtitle = title })
		task.wait(4)
	end

	-- ending: a befejezés neve, ha a fejezetnek több is van (a mentéshez).
	function stage.ending(payload, ending: string?)
		if stage.onEnding then
			stage.onEnding(ending)
		end
		storyEvent:FireAllClients("Ending", payload)
		task.wait(Config.EndingTime)
	end

	---------------------------------------------------------------------------
	-- Búvóhelyek
	---------------------------------------------------------------------------

	for _, spot in map.hideSpots do
		track(getPrompt(spot.part).Triggered:Connect(function(player: Player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not stage.hunting or occupants[spot] or not character or not root then
				return
			end
			-- Ha épp a sarkadban van, látná, hová bújsz.
			if stage.hunter:isChasing(player) and (stage.hunter.root.Position - root.Position).Magnitude < Config.HideMinDistance then
				stage.remark(stage.lines.TooCloseToHide, player)
				return
			end
			occupants[spot] = player
			getPrompt(spot.part).Enabled = false
			root.Anchored = true
			character:PivotTo(spot.inside)
			player:SetAttribute("HiddenIn", spot.part.Name)
			stage.sound("Door")
		end))
	end

	-- A kijövést a kliens kéri (E gomb vagy a képernyőn lévő gomb).
	track(storyEvent.OnServerEvent:Connect(function(player: Player, kind: any)
		if kind == "LeaveHide" and player:GetAttribute("HiddenIn") ~= "" then
			leaveHiding(player)
		end
	end))

	---------------------------------------------------------------------------
	-- Üldözés
	---------------------------------------------------------------------------

	-- Kis zenedobozok: megnyugtatják, de utána egy ideig nem húzhatók fel újra.
	for _, calmBox in map.calmBoxes do
		local prompt = getPrompt(calmBox)
		track(prompt.Triggered:Connect(function()
			if not stage.hunting then
				return
			end
			prompt.Enabled = false
			stage.hunter:calm(Config.CalmDuration)
			stage.playTune(calmBox, "lullaby")
			stage.remark(stage.lines.Calmed)
			task.delay(Config.CalmDuration, function()
				stage.playTune(calmBox, "")
			end)
			task.delay(Config.CalmCooldown, function()
				if stage.active and stage.hunting then
					prompt.Enabled = true
				end
			end)
		end))
	end

	-- mode: "Hunt" = mindig tudja, hol vagy; "Patrol" = járőrözik, és csak akkor üldöz, ha meglát.
	function stage.startHunt(mode: string, graceTime: number)
		local hunter = stage.hunter
		stage.hunting = true
		workspace:SetAttribute("Hunting", true) -- a kliens ebből tudja, hogy mutassa a közelségjelzőt
		stage.setPlayerLights(true)
		for _, calmBox in map.calmBoxes do
			getPrompt(calmBox).Enabled = true
		end
		for _, spot in map.hideSpots do
			getPrompt(spot.part).Enabled = true
		end

		-- Ha elkap: nem halsz meg, csak "felébredsz" az ellenőrzőponton.
		hunter.onCatch = function(player: Player)
			player:SetAttribute("SafeUntil", os.clock() + Config.CaughtSafeTime)
			storyEvent:FireClient(player, "Effect", "Caught")
			storyEvent:FireClient(player, "Sound", "Caught")
			hunter:calm(3)
			task.delay(0.5, function()
				if player.Character then
					player.Character:PivotTo(CFrame.new(stage.checkpoint + Vector3.new(0, 4, 0)))
				end
				stage.remark(stage.lines.Caught[math.random(#stage.lines.Caught)], player)
			end)
		end
		hunter.onSpot = function(player: Player)
			stage.sound("Spotted")
			stage.remark(stage.lines.Spotted[math.random(#stage.lines.Spotted)])
		end

		hunter:calm(graceTime, mode)

		-- Üldözés közben időnként megszólal.
		task.spawn(function()
			while stage.active and stage.hunting do
				task.wait(math.random(12, 20))
				if stage.active and stage.hunting and (hunter.mode == "Hunt" or hunter.mode == "Patrol") then
					stage.remark(stage.lines.Taunts[math.random(#stage.lines.Taunts)])
				end
			end
		end)
	end

	function stage.stopHunt()
		stage.hunting = false
		workspace:SetAttribute("Hunting", false)
		stage.hunter.onCatch = nil
		stage.hunter.onSpot = nil
		stage.hunter:setMode("Idle")
		for _, player in Players:GetPlayers() do
			leaveHiding(player)
		end
		for _, calmBox in map.calmBoxes do
			getPrompt(calmBox).Enabled = false
			stage.playTune(calmBox, "")
		end
		for _, spot in map.hideSpots do
			getPrompt(spot.part).Enabled = false
		end
	end

	-- A fejezet végén (hiba esetén is) mindent elenged.
	function stage.cleanup()
		stage.active = false
		stage.hunting = false
		workspace:SetAttribute("Hunting", false)
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, character in extras do
			character:destroy()
		end
	end

	return stage
end

return Stage
