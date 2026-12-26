--!nonstrict
-- Hangok. Csak a Robloxszal telepített alaphangokat használja (rbxasset://sounds/...),
-- más sebességgel lejátszva, így semmit nem kell feltölteni, és jogilag sem gond.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local event = ReplicatedStorage:WaitForChild("TownEvent")

local PING = "rbxasset://sounds/electronicpingshort.wav"
local BASS = "rbxasset://sounds/bass.wav"
local SWITCH = "rbxasset://sounds/switch.wav"
local THUD = "rbxasset://sounds/action_jump_land.mp3"

local function play(id: string, speed: number, volume: number)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.PlaybackSpeed = speed
	sound.Volume = volume
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 5)
end

-- { fájl, sebesség, hangerő, szünet utána }
local EFFECTS = {
	Bell = { { PING, 0.3, 0.9, 0.7 }, { PING, 0.3, 0.8, 0.7 }, { PING, 0.3, 0.7, 0 } },
	Tick = { { PING, 1.2, 0.4, 0 } },
	Lamp = { { SWITCH, 0.6, 0.8, 0 } },
	Knock = { { THUD, 0.8, 1, 0.2 }, { THUD, 0.8, 1, 0.2 }, { THUD, 0.75, 1, 0 } },
	Letter = { { PING, 1.6, 0.35, 0 } },
	Twist = { { BASS, 0.4, 1, 0.25 }, { BASS, 0.33, 1, 0 } },
	Call = { { BASS, 0.22, 1, 0.5 }, { PING, 0.18, 0.7, 0 } },
	Below = { { BASS, 0.16, 1, 0 }, { BASS, 0.13, 1, 0.45 } },
	Good = { { PING, 1, 0.4, 0.14 }, { PING, 1.26, 0.4, 0.14 }, { PING, 1.5, 0.45, 0 } },
	Caught = { { BASS, 0.3, 1, 0.3 }, { PING, 0.25, 0.9, 0 } },
}

event.OnClientEvent:Connect(function(kind, name)
	local steps = if kind == "Sound" then EFFECTS[name] elseif kind == "Caught" then EFFECTS.Caught else nil
	if steps then
		for _, step in steps do
			play(step[1], step[2], step[3])
			if step[4] > 0 then
				task.wait(step[4])
			end
		end
	end
end)

-- Szívverés: gyorsul, ahogy a veszély nő, vagy ahogy a vadász közeledik.
while true do
	local pause = 0.3
	if player:GetAttribute("Alive") then
		local threat = player:GetAttribute("Danger") or 0
		local hunterName = workspace:GetAttribute("Hunter")
		local map = workspace:FindFirstChild("Map")
		local actors = map and map:FindFirstChild("Actors")
		local hunter = hunterName and actors and actors:FindFirstChild(hunterName)
		local hunterRoot = hunter and hunter:FindFirstChild("HumanoidRootPart")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if hunterRoot and root then
			threat = math.max(threat, 1 - (hunterRoot.Position - root.Position).Magnitude / 40)
		end
		if threat > 0.05 then
			play(BASS, 0.3, 0.2 + threat * 0.6)
			task.wait(0.18)
			play(BASS, 0.26, 0.15 + threat * 0.5)
			pause = 1.1 - math.min(threat, 1) * 0.7
		end
	end
	task.wait(pause)
end
