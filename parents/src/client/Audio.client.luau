--!nonstrict
-- Hangok. Csak a Robloxszal telepített alaphangokat használja (rbxasset://sounds/...),
-- más sebességgel lejátszva, így semmit nem kell feltölteni, és jogilag sem gond.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local event = ReplicatedStorage:WaitForChild("HomeEvent")

local PING = "rbxasset://sounds/electronicpingshort.wav"
local BASS = "rbxasset://sounds/bass.wav"
local THUD = "rbxasset://sounds/action_jump_land.mp3"

local function play(id: string, speed: number, volume: number)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.PlaybackSpeed = speed
	sound.Volume = volume
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 4)
end

-- { fájl, sebesség, hangerő, szünet utána }
local EFFECTS = {
	Good = { { PING, 1, 0.4, 0.1 }, { PING, 1.26, 0.4, 0.1 }, { PING, 1.5, 0.45, 0 } },
	Bad = { { PING, 0.6, 0.5, 0.16 }, { PING, 0.5, 0.5, 0.16 }, { PING, 0.4, 0.5, 0 } },
	Buy = { { PING, 1.5, 0.4, 0.08 }, { PING, 2, 0.4, 0 } },
	Morning = { { PING, 1, 0.4, 0.18 }, { PING, 1.12, 0.4, 0.18 }, { PING, 1.26, 0.4, 0.18 }, { PING, 1.5, 0.45, 0 } },
	Night = { { PING, 0.9, 0.35, 0.3 }, { PING, 0.75, 0.35, 0.3 }, { PING, 0.6, 0.35, 0 } },
	Report = { { PING, 1, 0.4, 0.12 }, { PING, 1, 0.4, 0.12 }, { PING, 1, 0.4, 0.12 }, { PING, 1.5, 0.5, 0 } },
	Grounded = { { THUD, 0.6, 1, 0.05 }, { BASS, 0.5, 0.9, 0.35 }, { PING, 1.2, 0.4, 0.1 }, { PING, 1.5, 0.4, 0.1 }, { PING, 2, 0.45, 0 } },
}

event.OnClientEvent:Connect(function(kind, name)
	local steps = if kind == "Sound" then EFFECTS[name] elseif kind == "Grounded" then EFFECTS.Grounded else nil
	if steps then
		for _, step in steps do
			play(step[1], step[2], step[3])
			if step[4] > 0 then
				task.wait(step[4])
			end
		end
	end
end)
