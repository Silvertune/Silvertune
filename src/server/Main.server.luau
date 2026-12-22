--!nonstrict
-- Belépési pont a szerveren: felépíti a pályát, létrehozza a lányt, lejátssza a fejezetet,
-- majd mindent töröl, és jön a következő fejezet.
--
-- Teszteléshez a kezdő fejezet a Studio parancssorából állítható (Play előtt):
--   workspace:SetAttribute("StartChapter", 2)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapBuilder = require(script.Parent:WaitForChild("MapBuilder"))
local Companion = require(script.Parent:WaitForChild("Companion"))
local Stage = require(script.Parent:WaitForChild("Stage"))

local CHAPTERS = {
	require(script.Parent:WaitForChild("Chapter1")),
	require(script.Parent:WaitForChild("Chapter2")),
	require(script.Parent:WaitForChild("Chapter3")),
}

-- Ezen az egy csatornán beszél a szerver és a kliens (szöveg, cél, hang, effektek).
local storyEvent = Instance.new("RemoteEvent")
storyEvent.Name = "StoryEvent"
storyEvent.Parent = ReplicatedStorage

local current = workspace:GetAttribute("StartChapter")
if type(current) ~= "number" or not CHAPTERS[current] then
	current = 1
end

while true do
	local chapter = CHAPTERS[current]
	local map = MapBuilder.build()
	local companion = Companion.new(map.companionStart, map.folder)
	local stage = Stage.new(map, companion, storyEvent)

	-- Mindenki friss karakterrel indul az előszobában.
	storyEvent:FireAllClients("Reset")
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			player:LoadCharacter()
		end)
	end

	local ok, problem = pcall(function()
		if chapter.prepare then
			chapter.prepare(stage)
		end
		stage.begin(current, chapter.Title, chapter.Mood)
		chapter.run(stage)
	end)
	stage.cleanup()
	companion:destroy()
	map.folder:Destroy()

	if ok then
		current = current % #CHAPTERS + 1
	else
		-- Hiba után ugyanaz a fejezet indul újra.
		warn("[Main] Hiba a fejezet futása közben:", problem)
		task.wait(3)
	end
end
