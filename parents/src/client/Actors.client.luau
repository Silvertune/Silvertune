--!nonstrict
-- A szülők mozdulatai: ugrálás, hiszti, pörgés. A szerver csak azt mondja meg, ki mit csinál
-- ("Act") és hol ("Home"); a mozgást minden gép maga számolja, így akadozó internettel is sima.
-- Itt jelöljük meg a saját rosszalkodó családtagokat is, hogy falon át is látsszanak.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local actors = workspace:WaitForChild("Map"):WaitForChild("Actors")
local rgb = Color3.fromRGB
local states = {} -- modellenként: { act, since, from, glow }

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(x, y, z)
end

local function up(home: CFrame, height: number): CFrame
	return home + Vector3.new(0, height, 0)
end

-- home: a gyökér alaphelye; t: mióta csinálja; h: a gyökér magassága a talaj fölött
local MOVES = {
	jump = function(home, t)
		local hop = math.abs(math.sin(t * 4.2))
		local flip = if math.floor(t * 4.2 / math.pi) % 3 == 2 then (t * 4.2 % math.pi) / math.pi * math.pi * 2 else 0
		return up(home, hop * 4) * turn(0, flip, math.sin(t * 8.4) * 0.12)
	end,
	munch = function(home, t)
		return home * turn(-math.abs(math.sin(t * 9)) * 0.14, 0, math.sin(t * 4) * 0.05)
	end,
	draw = function(home, t)
		return up(home, math.abs(math.sin(t * 5)) * 0.4) * turn(0, math.sin(t * 6) * 0.35, math.sin(t * 6) * 0.1)
	end,
	sit = function(home, t)
		return home * turn(math.sin(t * 2) * 0.06, 0, math.sin(t * 3) * 0.04)
	end,
	lie = function(home, t)
		return up(home, math.sin(t * 2) * 0.08)
	end,
	stomp = function(home, t)
		local side = math.sin(t * 7)
		return up(home, math.abs(side) * 1.1) * turn(0, math.sin(t * 1.6) * 0.8, side * 0.22)
	end,
	dance = function(home, t)
		return up(home, math.abs(math.sin(t * 6)) * 0.7) * turn(0, math.sin(t * 3) * 0.6, 0)
	end,
	nod = function(home, t)
		return home * turn(-math.abs(math.sin(t * 5)) * 0.2, 0, 0)
	end,
	chore = function(home, t)
		return home * turn(-0.15, math.sin(t * 5) * 0.5, 0)
	end,
	-- Hanyatt a földön, pörögve
	tantrum = function(home, t, h)
		return CFrame.new(home.Position + Vector3.new(0, 1 - h + math.abs(math.sin(t * 14)) * 0.5, 0)) * turn(0, t * 7, 0) * turn(math.pi / 2, 0, math.sin(t * 20) * 0.2)
	end,
	-- GROUNDED! Felrepül, pörög, visszahuppan
	spin = function(home, t)
		local part = math.min(t / 1.4, 1)
		return up(home, math.sin(part * math.pi) * 6) * turn(0, part * math.pi * 8, 0)
	end,
	throw = function(home, t)
		local swing = t % 1.4 / 1.4
		return up(home, math.sin(swing * math.pi) * 1.2) * turn(if swing < 0.5 then 0.25 else -0.3, math.sin(t * 2) * 0.4, 0)
	end,
	sing = function(home, t)
		return up(home, math.abs(math.sin(t * 3)) * 0.3) * turn(0.12 + math.sin(t * 3) * 0.16, math.sin(t * 1.5) * 0.5, math.sin(t * 3) * 0.12)
	end,
	-- Oda-vissza gurul a házban
	skate = function(home, t)
		local slide = math.sin(t * 2.2)
		return home * CFrame.new(slide * 4, math.max(0, math.sin(t * 4.4)) * 0.9, 0) * turn(0, math.pi / 2, -math.cos(t * 2.2) * 0.2)
	end,
	-- Körbe-körbe az udvaron
	race = function(home, t)
		local angle = t * 3
		return CFrame.new(home.Position + Vector3.new(math.cos(angle) * 3.6, 0, math.sin(angle) * 3.6)) * turn(0, math.pi - angle, 0) * turn(0, 0, 0.22)
	end,
	hug = function(home, t)
		return up(home, math.abs(math.sin(t * 4)) * 0.35) * turn(-0.12, math.sin(t * 2) * 0.35, math.sin(t * 4) * 0.12)
	end,
	sulk = function(home, t)
		return up(home, if t % 1.6 < 0.25 then math.sin(t % 1.6 / 0.25 * math.pi) * 0.5 else 0) * turn(-0.2, math.sin(t * 1.3) * 0.25, 0)
	end,
	lamp = function(home, t)
		return home * turn(0, 0, math.sin(t * 16) * 0.02)
	end,
}

local function burst(position: Vector3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(position)
	anchor.Parent = workspace
	for _, color in { rgb(255, 80, 90), rgb(255, 206, 80), rgb(90, 180, 255), rgb(120, 220, 130) } do
		local confetti = Instance.new("ParticleEmitter")
		confetti.Color = ColorSequence.new(color)
		confetti.Size = NumberSequence.new(0.55, 0.3)
		confetti.Lifetime = NumberRange.new(1.2, 2.2)
		confetti.Speed = NumberRange.new(14, 26)
		confetti.SpreadAngle = Vector2.new(60, 60)
		confetti.RotSpeed = NumberRange.new(-300, 300)
		confetti.Acceleration = Vector3.new(0, -26, 0)
		confetti.Rate = 0
		confetti.Parent = anchor
		confetti:Emit(16)
	end
	task.delay(3, function()
		anchor:Destroy()
	end)
end

local function animate()
	local now = os.clock()
	local house = player:GetAttribute("Home")
	for _, model in actors:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart")
		local state = states[model]
		if not state then
			state = { act = nil, since = now, glow = nil }
			states[model] = state
		end
		local act = model:GetAttribute("Act")
		local home = model:GetAttribute("Home")
		if root and home then
			if act ~= state.act then
				state.act = act
				state.since = now
				if act == "spin" then
					burst(root.Position)
				end
			end
			local move = act and MOVES[act]
			if move then
				root.CFrame = move(home, now - state.since, model:GetAttribute("Height") or 3)
			end
		end
		local naughty = house ~= nil and model:GetAttribute("House") == house and model:GetAttribute("Options") ~= nil and workspace:GetAttribute("FilmMode") ~= true
		if naughty and not state.glow then
			local glow = Instance.new("Highlight")
			glow.FillColor = rgb(255, 70, 70)
			glow.FillTransparency = 0.8
			glow.OutlineColor = rgb(255, 70, 70)
			glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			glow.Parent = model
			state.glow = glow
		elseif not naughty and state.glow then
			state.glow:Destroy()
			state.glow = nil
		end
	end
	for model in states do
		if model.Parent ~= actors then
			states[model] = nil
		end
	end
end

RunService.RenderStepped:Connect(animate)
