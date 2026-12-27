--!nonstrict
-- Hangok. Csak a Robloxszal telepített alaphangokat használja (rbxasset://sounds/...),
-- más sebességgel lejátszva, így semmit nem kell feltölteni, és jogilag sem gond.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local event = ReplicatedStorage:WaitForChild("HamsterEvent")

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
	Buy = { { PING, 1.2, 0.4, 0.08 }, { PING, 1.6, 0.45, 0 } },
	Grow = { { PING, 0.8, 0.5, 0.12 }, { PING, 1, 0.5, 0.12 }, { PING, 1.26, 0.5, 0.12 }, { PING, 1.6, 0.6, 0 } },
	Ask = { { PING, 1.5, 0.35, 0.15 }, { PING, 1.9, 0.35, 0 } },
	Burp = { { BASS, 0.5, 1, 0.1 }, { BASS, 0.36, 1, 0.1 }, { BASS, 0.28, 1, 0 } },
	Yawn = { { BASS, 0.7, 0.6, 0.25 }, { BASS, 0.55, 0.6, 0.3 }, { BASS, 0.4, 0.6, 0 } },
	Warn = { { PING, 0.6, 0.5, 0.25 }, { PING, 0.6, 0.5, 0.25 }, { PING, 0.6, 0.5, 0 } },
	Bonk = { { THUD, 0.6, 1, 0.08 }, { SWITCH, 0.5, 0.8, 0 } },
	Hungry = { { BASS, 0.34, 0.8, 0.3 }, { BASS, 0.3, 0.8, 0 } },
	Countdown = { { PING, 0.7, 0.6, 1.1 }, { PING, 0.7, 0.6, 1.1 }, { PING, 0.7, 0.6, 1.1 }, { PING, 1.4, 0.7, 0 } },
	Launch = { { BASS, 0.2, 1, 0.4 }, { BASS, 0.3, 1, 0.4 }, { BASS, 0.45, 1, 0.4 }, { BASS, 0.7, 0.8, 0 } },
	Star = { { PING, 1.6, 0.5, 0.1 }, { PING, 2, 0.5, 0.1 }, { PING, 2.5, 0.5, 0 } },
}

local pickStep, pickedAt, munchAt = 0, 0, 0

event.OnClientEvent:Connect(function(kind, name)
	local now = os.clock()
	if kind == "Pick" then
		-- Egymás utáni felszedésnél egyre magasabb hang.
		pickStep = if now - pickedAt < 1.2 then math.min(pickStep + 1, 10) else 0
		pickedAt = now
		play(PING, 1.2 + pickStep * 0.12, 0.25)
	elseif kind == "Fed" then
		if now - munchAt > 0.16 then
			munchAt = now
			play(THUD, 1.5 + math.random() * 0.5, 0.35)
		end
	elseif kind == "Sound" and EFFECTS[name] then
		for _, step in EFFECTS[name] do
			play(step[1], step[2], step[3])
			if step[4] > 0 then
				task.wait(step[4])
			end
		end
	end
end)
