--!nonstrict
-- 3. fejezet: The Last Note. Theo az ellenfél, Lumi segít. A gyertyafény megvéd,
-- a végén a játékosok három befejezés közül választanak.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Story = require(Shared:WaitForChild("Story"))
local Text = Story.Chapter3

local CANDLE_SPOTS = {
	Vector3.new(-26, 2, 18), -- nappali, dohányzóasztal
	Vector3.new(-37, 2, -27), -- hálószoba, éjjeliszekrény
	Vector3.new(37, 3.3, 11), -- konyhapult
	Vector3.new(-6.8, 2, 28.5), -- előszoba, cipősszekrény
	Vector3.new(34, 1.5, -24.5), -- zeneszoba, zongoraszék
}

local Chapter3 = { Title = Text.Title, Mood = "dark" }

-- A 2. fejezet végállapota: a polc félretolva, a titkos szoba nyitva.
function Chapter3.prepare(stage)
	local map = stage.map
	for _, cup in map.cups do
		cup:Destroy()
	end
	stage.slide(map.secretShelf, Vector3.new(7, 0, 0), 0)
	stage.setVisible(map.secretPanel, false)
end

-- Szavazás: mindenki választ egy tárgyat, a többség dönt; döntetlennél az elsőként leadott.
-- Az első szavazat után Config.VoteTime másodperc van hátra.
local function vote(stage, options): string
	local votes: { [Player]: string } = {}
	local order: { string } = {}
	local deadline = math.huge

	for _, option in options do
		local prompt = stage.getPrompt(option.part)
		prompt.ActionText = option.action
		prompt.ObjectText = option.object
		prompt.Enabled = true
		stage.track(prompt.Triggered:Connect(function(player: Player)
			votes[player] = option.name
			table.insert(order, option.name)
			deadline = math.min(deadline, os.clock() + Config.VoteTime)
			stage.sound("Pickup")
			if #Players:GetPlayers() > 1 then
				stage.remark(Text.Voted, player)
			end
		end))
	end

	local function everyoneVoted(): boolean
		local players = Players:GetPlayers()
		for _, player in players do
			if not votes[player] then
				return false
			end
		end
		return #players > 0
	end

	while not everyoneVoted() and os.clock() < deadline do
		task.wait(0.2)
	end
	for _, option in options do
		stage.getPrompt(option.part).Enabled = false
	end

	local counts: { [string]: number } = {}
	for _, name in votes do
		counts[name] = (counts[name] or 0) + 1
	end
	local winner = order[1]
	for _, name in order do
		if (counts[name] or 0) > (counts[winner] or 0) then
			winner = name
		end
	end
	return winner
end

function Chapter3.run(stage)
	local map = stage.map
	local lumi = stage.companion

	-- 1. Lumi elmondja az igazat
	stage.setPlayerLights(true)
	stage.playTune(map.blackBox, "dark")
	stage.setObjective(Text.Objectives.Listen)
	stage.sayAll(Text.Intro)

	stage.effect("Glitch")
	stage.sound("LightsOut")
	local theo = stage.addCharacter(Config.Theo, CFrame.new(-26, 3, 33))
	theo.huntSpeed = Config.TheoSpeed
	stage.setHunter(theo, Text.Hunter)
	stage.sayAll(Text.TheoArrives)
	lumi:teleport(CFrame.new(29, 3, -17))
	stage.playTune(map.musicBox, "full")

	-- 2. Gyertyák: égő gyertya közelében Theo nem bánthat.
	local lit: { [BasePart]: boolean } = {}
	theo.isSafe = function(position: Vector3): boolean
		for candle in lit do
			local offset = candle.Position - position
			if Vector3.new(offset.X, 0, offset.Z).Magnitude < Config.CandleSafeRadius then
				return true
			end
		end
		return false
	end

	local total = #CANDLE_SPOTS
	local count = 0
	local allLit = Instance.new("BindableEvent")
	for _, position in CANDLE_SPOTS do
		local candle = MapBuilder.candle(map.folder, position)
		local prompt = stage.getPrompt(candle)
		prompt.Enabled = true
		prompt.Triggered:Once(function()
			prompt.Enabled = false
			lit[candle] = true
			MapBuilder.setCandle(candle, true)
			count += 1
			theo.huntSpeed += Config.TheoSpeedPerCandle
			stage.sound("Pickup")
			stage.setObjective(string.format(Text.Objectives.Candles, count, total))
			if count >= total then
				allLit:Fire()
			end
		end)
	end
	stage.setObjective(string.format(Text.Objectives.Candles, count, total))
	stage.startHunt("Hunt", Config.HuntGraceTime)
	allLit.Event:Wait()
	allLit:Destroy()

	-- 3. A fekete doboz
	stage.setObjective(Text.Objectives.TakeBox)
	stage.sayAll(Text.CandlesDone)
	stage.waitForUse(map.blackBox, "Take")
	stage.setVisible(map.blackBox, false)
	stage.playTune(map.blackBox, "")
	for candle in lit do
		MapBuilder.setCandle(candle, false)
	end
	lit = {}
	stage.effect("Glitch")
	stage.sound("LightsOut")
	theo:calm(4) -- egy kis előny, mielőtt utánad ered
	stage.setObjective(Text.Objectives.PlaceBox)
	stage.sayAll(Text.BoxTaken)
	stage.waitForUse(map.musicBox, "Place the black box")

	-- 4. A két dallam
	stage.stopHunt()
	stage.setObjective("")
	stage.slide(map.blackBox, map.musicBox.Position + Vector3.new(0, 0, 1.3) - map.blackBox.Position, 0)
	stage.setVisible(map.blackBox, true)
	stage.playTune(map.blackBox, "dark")
	theo:teleport(CFrame.lookAt(Vector3.new(26, 3, -10), Vector3.new(26, 3, -22)))
	stage.sayAll(Text.Duel)
	theo:fade(2.5)
	stage.sound("Caught")
	stage.playTune(map.blackBox, "")

	-- 5. Hajnal
	stage.setLighting("dawn")
	stage.setPlayerLights(false)
	lumi:setMode("Follow")
	stage.sayAll(Text.Aftermath)

	-- 6. Választás
	MapBuilder.addPrompt(lumi.root, "Ask her to come", "Lumi")
	stage.setObjective(Text.Objectives.Choose)
	local choice = vote(stage, {
		{ name = "Stay", part = map.kitchenTable, action = "Stay for tea", object = "Kitchen table" },
		{ name = "Leave", part = map.frontDoor, action = "Leave", object = "Front door" },
		{ name = "Together", part = lumi.root, action = "Ask her to come", object = "Lumi" },
	})

	stage.setObjective("")
	lumi:setMode("Idle")
	stage.effect("Blackout")
	task.wait(1.2)
	if choice == "Stay" then
		stage.gatherPlayers(Vector3.new(29, 0, 12))
		lumi:teleport(CFrame.lookAt(Vector3.new(29, 3, 18), Vector3.new(29, 3, 12)))
	else
		stage.openDoor(map.frontDoor)
		stage.gatherPlayers(Vector3.new(0, 0, 44)) -- a fűben, a ház felé nézve
		local lumiPosition = if choice == "Leave" then Vector3.new(0, 3, 27) else Vector3.new(0, 3, 37)
		lumi:teleport(CFrame.lookAt(lumiPosition, Vector3.new(0, 3, 44)))
	end
	task.wait(4.5)
	stage.sayAll(Text[choice].Lines)
	stage.ending(Text[choice].Ending)
end

return Chapter3
