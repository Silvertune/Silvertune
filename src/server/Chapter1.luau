--!nonstrict
-- 1. fejezet: The Guest. Fentről lefelé olvasható, minden sor egy lépés a történetben.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Story = require(Shared:WaitForChild("Story"))
local Text = Story.Chapter1

local Chapter1 = { Title = Text.Title }

function Chapter1.run(stage)
	local map = stage.map
	local companion = stage.companion

	-- 1. Érkezés
	stage.setObjective(Text.Objectives.Welcome)
	stage.sayAll(Text.Intro)

	-- A raktár ajtaja végig megnyomható; hogy mi történik, az a történet állásától függ.
	local hasStorageKey = false
	local lastStorageRemark = 0
	local storagePrompt = stage.getPrompt(map.storageDoor)
	storagePrompt.Enabled = true
	stage.track(storagePrompt.Triggered:Connect(function(player)
		if hasStorageKey then
			storagePrompt.Enabled = false
			stage.openDoor(map.storageDoor)
			stage.remark(Text.StorageOpened)
			stage.setObjective(Text.Objectives.FrontKey)
		elseif os.clock() - lastStorageRemark > 4 then
			lastStorageRemark = os.clock()
			stage.remark(if stage.hunting then Text.StorageLockedHunt else Text.StorageLocked, player)
		end
	end))

	-- 2. Teázás
	companion:setMode("Follow")
	stage.collectAll(map.cups, Text.Objectives.Cups)
	stage.sayAll(Text.TeaReady)
	stage.setObjective(Text.Objectives.Table)
	stage.waitForUse(map.kitchenTable)
	stage.flicker(map.lamps[3], 4) -- a konyhai lámpa megrebben: az első furcsaság
	stage.sayAll(Text.TeaDone)

	-- 3. Plüssök
	stage.collectAll(map.plushies, Text.Objectives.Plushies)
	for _, lamp in map.lamps do
		stage.flicker(lamp, 3)
	end
	stage.effect("Glitch")
	stage.sayAll(Text.PlushiesDone)

	-- 4. A zenedoboz
	stage.setObjective(Text.Objectives.MusicBox)
	stage.waitForUse(map.musicBox)
	stage.playTune(map.musicBox, "lullaby")
	stage.sayAll(Text.MusicBoxWound)

	map.note.Transparency = 0
	stage.setObjective(Text.Objectives.Note)
	local reader = stage.waitForUse(map.note)
	stage.showNote(reader, Text.Note)
	-- A cetli utána is újraolvasható.
	local notePrompt = stage.getPrompt(map.note)
	notePrompt.Enabled = true
	stage.track(notePrompt.Triggered:Connect(function(player)
		stage.showNote(player, Text.Note)
	end))
	task.wait(8)

	-- 5. Üldözés és szökés
	companion:setMode("Idle")
	stage.playTune(map.musicBox, "")
	stage.say(Text.HuntStart[1])
	stage.setLighting("dark")
	companion:setFace("hunt")
	stage.effect("Glitch")
	stage.sound("LightsOut")
	stage.say(Text.HuntStart[2])
	stage.say(Text.HuntStart[3])

	local escaped = Instance.new("BindableEvent")
	local hasFrontKey = false

	stage.setObjective(Text.Objectives.StorageKey)
	local pillowPrompt = stage.getPrompt(map.pillow)
	pillowPrompt.Enabled = true
	stage.track(pillowPrompt.Triggered:Connect(function()
		pillowPrompt.Enabled = false
		hasStorageKey = true
		stage.sound("Pickup")
		stage.remark(Text.GotStorageKey)
		stage.setObjective(Text.Objectives.Storage)
	end))

	local keyPrompt = stage.getPrompt(map.frontDoorKey)
	keyPrompt.Enabled = true
	stage.track(keyPrompt.Triggered:Connect(function()
		hasFrontKey = true
		stage.sound("Pickup")
		map.frontDoorKey:Destroy()
		stage.remark(Text.GotFrontKey)
		stage.setObjective(Text.Objectives.Escape)
	end))

	local frontPrompt = stage.getPrompt(map.frontDoor)
	frontPrompt.Enabled = true
	stage.track(frontPrompt.Triggered:Connect(function(player)
		if hasFrontKey then
			frontPrompt.Enabled = false
			escaped:Fire()
		else
			stage.remark(Text.FrontDoorLocked, player)
		end
	end))

	stage.startHunt("Hunt", Config.HuntGraceTime)
	escaped.Event:Wait()
	escaped:Destroy()
	stage.stopHunt()

	-- 6. Cliffhanger: a kép elsötétül, és mire visszajön, minden olyan, mint érkezéskor.
	stage.openDoor(map.frontDoor)
	stage.setObjective("")
	stage.sayAll(Text.Escape)
	stage.effect("Blackout")
	task.wait(1.2) -- eddigre a képernyő már fekete, a játékos nem látja az átrendezést

	stage.closeDoor(map.frontDoor)
	stage.closeDoor(map.storageDoor)
	stage.setLighting("cozy")
	stage.setPlayerLights(false)
	companion:setFace("kind")
	companion:teleport(map.companionStart)
	stage.gatherPlayers(map.spawn.Position)
	stage.giveNamePlushies()

	task.wait(3.5)
	stage.sayAll(Text.Cliffhanger)
	stage.ending(Text.Ending)
end

return Chapter1
