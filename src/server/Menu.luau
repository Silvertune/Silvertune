--!nonstrict
-- Fejezetválasztó: megmutatja mindenkinek a menüt, és visszaadja, melyik fejezet nyert.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ballot = require(script.Parent:WaitForChild("Ballot"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Menu = {}

function Menu.choose(storyEvent: RemoteEvent, chapters): number
	local ballot = Ballot.new()
	local connections = {}

	local function unlocked(): number
		return math.min(Progress.groupUnlocked(), #chapters)
	end

	local function show(player: Player)
		local counts = ballot.counts()
		local list = {}
		for number, chapter in chapters do
			table.insert(list, { title = chapter.Title, votes = counts[number] or 0 })
		end
		storyEvent:FireClient(player, "Menu", {
			chapters = list,
			unlocked = unlocked(),
			endings = Progress.endingsSeen(player),
			players = #Players:GetPlayers(),
		})
	end

	local function showAll()
		for _, player in Players:GetPlayers() do
			show(player)
		end
	end

	table.insert(connections, storyEvent.OnServerEvent:Connect(function(player: Player, kind: any, number: any)
		-- A kliens bármit küldhet, ezért csak létező, megnyitott fejezetet fogadunk el.
		if kind == "PickChapter" and type(number) == "number" and chapters[number] and number <= unlocked() then
			ballot.cast(player, number)
			showAll()
		end
	end))
	table.insert(connections, Players.PlayerAdded:Connect(show))
	table.insert(connections, Progress.Changed:Connect(showAll))
	showAll()

	local choice = ballot.wait(Config.MenuVoteTime)
	for _, connection in connections do
		connection:Disconnect()
	end
	storyEvent:FireAllClients("MenuClosed")
	return choice
end

return Menu
