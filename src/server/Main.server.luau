--!nonstrict
-- Belépési pont a szerveren: felépíti a pályát és Lumit, megmutatja a fejezetválasztót,
-- lejátssza a fejezetet, majd mindent töröl. A fejezetek egymás után jönnek,
-- a legutolsó után (vagy ha a játékosok kérik) újra a menü.
--
-- Teszteléshez a menü átugorható a Studio parancssorából (Play előtt):
--   workspace:SetAttribute("StartChapter", 2)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local Companion = require(script.Parent:WaitForChild("Companion"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Menu = require(script.Parent:WaitForChild("Menu"))

local CHAPTERS = {
	require(script.Parent:WaitForChild("Chapter1")),
	require(script.Parent:WaitForChild("Chapter2")),
	require(script.Parent:WaitForChild("Chapter3")),
}

-- Ezen az egy csatornán beszél a szerver és a kliens (szöveg, cél, hang, menü, effektek).
local storyEvent = Instance.new("RemoteEvent")
storyEvent.Name = "StoryEvent"
storyEvent.Parent = ReplicatedStorage

Progress.start()

-- Kik kérték fejezet közben, hogy menjünk vissza a menübe. Csak akkor lépünk ki, ha mindenki.
local wantsMenu: { [Player]: boolean } = {}
local inChapter = false

local function countWantsMenu(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		if wantsMenu[player] then
			count += 1
		end
	end
	return count
end

storyEvent.OnServerEvent:Connect(function(player: Player, kind: any)
	if kind == "ReturnToMenu" and inChapter and not wantsMenu[player] then
		wantsMenu[player] = true
		local total = #Players:GetPlayers()
		if total > 1 then
			local text = string.format("%d of %d players want to go back to the chapter menu. [M]", countWantsMenu(), total)
			storyEvent:FireAllClients("Dialogue", { speaker = "", text = text, duration = 4 })
		end
	end
end)

local function respawnEveryone()
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			player:LoadCharacter()
		end)
	end
end

-- Lejátssza a fejezetet. Eredmény: "done", "menu" (kiléptek) vagy "error".
local function play(number: number, stage): string
	local chapter = CHAPTERS[number]
	local result = nil
	stage.onEnding = function(ending: string?)
		Progress.complete(number, ending)
	end

	wantsMenu = {}
	inChapter = true
	local thread = task.spawn(function()
		local ok, problem = pcall(function()
			if chapter.prepare then
				chapter.prepare(stage)
			end
			stage.begin(number, chapter.Title, chapter.Mood)
			chapter.run(stage)
		end)
		if not ok then
			warn("[Main] Hiba a fejezet futása közben:", problem)
		end
		result = if ok then "done" else "error"
	end)
	while not result do
		task.wait(0.2)
		local total = #Players:GetPlayers()
		if not result and total > 0 and countWantsMenu() >= total then
			task.cancel(thread)
			result = "menu"
		end
	end
	inChapter = false
	return result
end

local current = workspace:GetAttribute("StartChapter")
if type(current) ~= "number" or not CHAPTERS[current] then
	current = nil -- nil = a menü dönt
end

while true do
	local map = MapBuilder.build()
	local companion = Companion.new(map.companionStart, map.folder)
	local stage = Stage.new(map, companion, storyEvent)
	stage.setLighting("cozy")
	storyEvent:FireAllClients("Reset")
	respawnEveryone()

	if not current then
		current = Menu.choose(storyEvent, CHAPTERS)
		respawnEveryone() -- a menü alatt elkóborolhattak
	end

	local result = play(current, stage)
	stage.cleanup()
	companion:destroy()
	map.folder:Destroy()

	if result == "done" and current < #CHAPTERS then
		current += 1
	elseif result == "error" then
		task.wait(3) -- hiba után ugyanaz a fejezet indul újra
	else
		current = nil
	end
end
