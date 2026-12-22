--!nonstrict
-- 2. fejezet: The Voice in the Wall. Lopakodós: Lumi alvajáróként járőrözik,
-- és csak akkor üldöz, ha meglát. A hang a falból segít... vagy mégsem.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Story = require(Shared:WaitForChild("Story"))
local Text = Story.Chapter2

local GEAR_SPOTS = {
	Vector3.new(34, 1.9, -24.5), -- zongoraszék
	Vector3.new(-37, 2.4, -27), -- éjjeliszekrény
	Vector3.new(37, 3.7, 24), -- konyhapult
}
local LIVING_ROOM = Vector3.new(-26, 0, 11)

local Chapter2 = { Title = Text.Title }

function Chapter2.run(stage)
	local map = stage.map
	local companion = stage.companion

	-- Díszlet: a tea már az asztalon van, a csészék nem kallódnak szerteszét.
	for _, cup in map.cups do
		cup:Destroy()
	end
	for _, x in { 22.5, 24, 25.5 } do
		MapBuilder.cup(map.folder, Vector3.new(x, 3.6, 18))
	end
	stage.giveNamePlushies()

	-- 1. Teaidő
	stage.setObjective(Text.Objectives.Listen)
	stage.sayAll(Text.Intro)
	companion:setMode("Follow")
	stage.setObjective(Text.Objectives.Tea)
	stage.waitForUse(map.kitchenTable, "Drink the tea")
	stage.sound("Pickup")
	stage.sayAll(Text.TeaDrunk)

	-- 2. Éjszaka, a nappaliban ébredsz
	companion:setMode("Idle")
	stage.setObjective("")
	stage.effect("Blackout")
	task.wait(1.2)
	stage.setLighting("night")
	stage.setPlayerLights(true)
	stage.checkpoint = LIVING_ROOM
	stage.gatherPlayers(LIVING_ROOM)
	companion:setFace("sleep")
	companion:teleport(CFrame.new(26, 3, -12))
	task.wait(4.5)

	stage.sayAll(Text.Waking)
	stage.sound("Knock")
	stage.sayAll(Text.Knocking)
	stage.setObjective(Text.Objectives.Voice)
	stage.waitForUse(map.secretShelf, "Listen")
	stage.sayAll(Text.TheoIntro)

	-- 3. Fogaskerekek, miközben Lumi járőrözik
	local gears = {}
	for _, position in GEAR_SPOTS do
		table.insert(gears, MapBuilder.gear(map.folder, position))
	end
	stage.startHunt("Patrol", 2)
	stage.collectAll(gears, Text.Objectives.Gears)
	stage.remark(Text.GearsDone)
	stage.setObjective(Text.Objectives.Repair)
	stage.waitForUse(map.musicBox, "Repair")
	stage.stopHunt()

	-- 4. Az igazi dallam
	stage.sound("Pickup")
	stage.playTune(map.musicBox, "full")
	stage.setLighting("cozy")
	stage.setPlayerLights(false)
	companion:setFace("kind")
	stage.setObjective(Text.Objectives.Listen)
	companion:setMode("Follow")
	stage.sayAll(Text.Repaired)

	-- 5. A titkos ajtó
	stage.sound("Knock")
	stage.sayAll(Text.TheoCalls)
	stage.setObjective(Text.Objectives.Shelf)
	stage.waitForUse(map.secretShelf, "Push aside")
	stage.sound("Door")
	stage.slide(map.secretShelf, Vector3.new(7, 0, 0), 2)
	stage.openDoor(map.secretPanel)
	stage.sayAll(Text.Alcove)
	stage.setObjective(Text.Objectives.BlackBox)
	stage.waitForUse(map.blackBox, "Pick up")

	-- 6. Cliffhanger
	stage.setObjective("")
	companion:setMode("Idle")
	stage.playTune(map.musicBox, "")
	stage.playTune(map.blackBox, "dark")
	stage.setLighting("dark")
	stage.setPlayerLights(true)
	stage.effect("Glitch")
	stage.sound("LightsOut")
	stage.sayAll(Text.Cliffhanger)
	stage.ending(Text.Ending)
end

return Chapter2
