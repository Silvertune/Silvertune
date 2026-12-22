--!nonstrict
-- Hangok. Minden a Roblox beépített hangfájljaiból készül (rbxasset://sounds/...), így
-- semmit nem kell feltölteni: a zenedoboz dallamát hangonként, egyetlen csilingelésből játssza.
-- Bármelyik hang lecserélhető a Config.Sounds táblában.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local storyEvent = ReplicatedStorage:WaitForChild("StoryEvent")
local player = Players.LocalPlayer

local PING = "rbxasset://sounds/electronicpingshort.wav"
local BASS = "rbxasset://sounds/bass.wav"
local FOOTSTEPS = "rbxasset://sounds/action_footsteps_plastic.mp3"

-- Rövid hangok: { fájl, sebesség (magasság), hangerő }
local EFFECTS = {
	Pickup = { PING, 1.6, 0.35 },
	Spotted = { PING, 0.35, 0.9 },
	Caught = { BASS, 0.4, 1 },
	LightsOut = { "rbxasset://sounds/switch.wav", 0.6, 0.9 },
	Door = { "rbxasset://sounds/switch.wav", 0.45, 0.6 },
	Knock = { "rbxasset://sounds/action_jump_land.mp3", 0.8, 1 },
}

-- Dallamok: { félhang, hossz ütésben }. A félhang az alaphanghoz képest értendő, false = szünet.
local PHRASE_A = { { 0, 1 }, { 4, 1 }, { 7, 1 }, { 11, 2 }, { 9, 1 }, { 7, 1 }, { 4, 1 }, { 5, 1 }, { 2, 3 } }
local PHRASE_B = { { 2, 1 }, { 5, 1 }, { 9, 1 }, { 12, 2 }, { 11, 1 }, { 9, 1 }, { 7, 1 }, { 6, 1 }, { 7, 3 } }
local PHRASE_END = { { 12, 1 }, { 11, 1 }, { 7, 1 }, { 9, 2 }, { 5, 1 }, { 4, 1 }, { 2, 1 }, { -1, 1 }, { 0, 4 } }
local TUNES = {
	-- Az altatódal vége hiányzik: mindig ugyanott akad el.
	lullaby = { beat = 0.36, base = 1, phrases = { PHRASE_A, PHRASE_B } },
	-- Megjavítva: végre lezárul.
	full = { beat = 0.36, base = 1, phrases = { PHRASE_A, PHRASE_B, PHRASE_A, PHRASE_END } },
	-- A fekete doboz: ugyanaz a dallam lassan és mélyen.
	dark = { beat = 0.6, base = 0.45, phrases = { PHRASE_A, PHRASE_END } },
}

local function play(id: string, speed: number, volume: number, parent: Instance)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.PlaybackSpeed = speed
	sound.Volume = volume
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 70
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, 4)
	return sound
end

local function playEffect(name: string)
	local effect = EFFECTS[name]
	if not effect then
		return
	end
	local custom = Config.Sounds[name]
	if custom and custom ~= "" then
		play(custom, 1, 1, SoundService)
	elseif name == "Knock" then
		for _ = 1, 3 do
			play(effect[1], effect[2], effect[3], SoundService)
			task.wait(0.45)
		end
	else
		play(effect[1], effect[2], effect[3], SoundService)
	end
end

storyEvent.OnClientEvent:Connect(function(kind, payload)
	if kind == "Sound" then
		playEffect(payload)
	end
end)

-------------------------------------------------------------------------------
-- Zenedobozok: a szerver a "Tune" attribútumba írja, mit játsszon a doboz
-------------------------------------------------------------------------------

local function runTune(box: BasePart, name: string)
	local function stillPlaying(): boolean
		return box.Parent ~= nil and box:GetAttribute("Tune") == name
	end

	if name ~= "dark" and Config.Sounds.MusicBox ~= "" then
		local sound = Instance.new("Sound")
		sound.SoundId = Config.Sounds.MusicBox
		sound.Looped = true
		sound.RollOffMaxDistance = 70
		sound.Parent = box
		sound:Play()
		while stillPlaying() do
			task.wait(0.2)
		end
		sound:Destroy()
		return
	end

	local tune = TUNES[name]
	while tune and stillPlaying() do
		for _, phrase in tune.phrases do
			for _, note in phrase do
				if not stillPlaying() then
					return
				end
				play(PING, tune.base * 2 ^ (note[1] / 12), 0.5, box)
				task.wait(note[2] * tune.beat)
			end
		end
		task.wait(tune.beat * 3)
	end
end

local function watchBox(box: Instance)
	local function update()
		local name = box:GetAttribute("Tune")
		if type(name) == "string" and name ~= "" then
			task.spawn(runTune, box, name)
		end
	end
	box:GetAttributeChangedSignal("Tune"):Connect(update)
	update()
end

CollectionService:GetInstanceAddedSignal("MusicBox"):Connect(watchBox)
for _, box in CollectionService:GetTagged("MusicBox") do
	task.spawn(watchBox, box)
end

-------------------------------------------------------------------------------
-- Szívverés és az üldöző lépései: üldözés közben hallani, milyen közel van
-------------------------------------------------------------------------------

-- Az éppen üldöző szereplő (Lumi vagy Theo); a szerver a Hunter attribútumba írja a nevét.
local function getHunterRoot(): BasePart?
	local map = workspace:FindFirstChild("Map")
	local hunter = map and map:FindFirstChild(workspace:GetAttribute("Hunter") or Config.Companion.Name)
	return hunter and hunter:FindFirstChild("HumanoidRootPart")
end

task.spawn(function()
	while true do
		local pause = 0.3
		local hunterRoot = getHunterRoot()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if workspace:GetAttribute("Hunting") and hunterRoot and root then
			local closeness = math.clamp(1 - ((hunterRoot.Position - root.Position).Magnitude - 6) / 26, 0, 1)
			if closeness > 0 then
				play(BASS, 0.3, 0.25 + closeness * 0.6, SoundService)
				task.wait(0.18)
				play(BASS, 0.26, 0.15 + closeness * 0.5, SoundService)
				pause = 1.1 - closeness * 0.65
			end
		end
		task.wait(pause)
	end
end)

task.spawn(function()
	local steps: Sound? = nil
	while true do
		task.wait(0.1)
		local hunterRoot = getHunterRoot()
		if hunterRoot then
			if not steps or steps.Parent ~= hunterRoot then
				steps = Instance.new("Sound")
				steps.Name = "Footsteps"
				steps.SoundId = FOOTSTEPS
				steps.Looped = true
				steps.Volume = 0.5
				steps.RollOffMinDistance = 6
				steps.RollOffMaxDistance = 45
				steps.Parent = hunterRoot
			end
			local velocity = hunterRoot.AssemblyLinearVelocity
			local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			steps.PlaybackSpeed = math.clamp(speed / 9, 0.6, 1.5)
			if speed > 1 and not steps.IsPlaying then
				steps:Play()
			elseif speed <= 1 and steps.IsPlaying then
				steps:Stop()
			end
		end
	end
end)
