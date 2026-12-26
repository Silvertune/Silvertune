--!nonstrict
-- A 6-10. szabály, a csatornaépítő videók történeteiből. A felület leírása a Rules elején van.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent:WaitForChild("Common"))
local Figures = require(script.Parent:WaitForChild("Figures"))
local Walker = require(script.Parent:WaitForChild("Walker"))
local flatDistance, pick, shuffled, nearest, farPoint = Common.flatDistance, Common.pick, Common.shuffled, Common.nearest, Common.farPoint

local rgb = Color3.fromRGB

local function seconds(left: number): string
	return tostring(math.max(0, math.ceil(left)))
end

-- Aki egy kérdés közben szállt be, azt az a kérdés még nem bünteti.
local function excused(ctx, person, needed: number): boolean
	local joined = ctx.state.joined[person.player]
	return ctx.protected(person) or (joined ~= nil and os.clock() - joined < needed)
end

local function noteJoin(ctx, person)
	ctx.state.joined[person.player] = os.clock()
end

-------------------------------------------------------------------------------
-- Válaszmezők: nagy, világító körök felirattal. Oda kell állni.
-------------------------------------------------------------------------------

local PAD_RADIUS = 8

local function newPad(ctx, position: Vector3, color: Color3)
	local disc = Instance.new("Part")
	disc.Name = "Pad"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Size = Vector3.new(0.2, PAD_RADIUS * 2, PAD_RADIUS * 2)
	disc.CFrame = CFrame.new(position.X, 0.3, position.Z) * CFrame.Angles(0, 0, math.rad(90))
	disc.Color = color
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.45
	disc.Parent = ctx.folder
	local sign = Instance.new("BillboardGui")
	sign.Name = "Sign"
	sign.Size = UDim2.new(14, 0, 7, 0) -- studban, így távolról kisebb
	sign.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	sign.AlwaysOnTop = true
	sign.Parent = disc
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Size = UDim2.new(1, 0, 1, 0)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = rgb(255, 255, 255)
	text.TextStrokeTransparency = 0.2
	text.Text = ""
	text.Parent = sign
	return { position = position, text = text, disc = disc }
end

local function clearPads(pads)
	for _, pad in pads do
		pad.disc:Destroy()
	end
end

local function padAt(pads, position: Vector3): number?
	for index, pad in pads do
		if flatDistance(pad.position, position) < PAD_RADIUS then
			return index
		end
	end
	return nil
end

-------------------------------------------------------------------------------
-- 6. Senki sem néz fel. A csavar után alulról is jöhet: olyankor felfelé kell nézni.
-------------------------------------------------------------------------------

local Sky = {
	Id = "sky",
	Warden = true,
	Title = "NOBODY LOOKS UP",
	Hint = "When it calls from above, turn your camera to the ground.",
	Twist = "NOW IT ALSO COMES FROM BELOW",
	Duration = Config.Sky.Duration,
	Clock = 19.6,
}

local HIDDEN, LOW, LOWER = 320, 84, 72

local function moveGiant(state, height: number, time: number)
	local frame = CFrame.new(30, height, 30) * CFrame.Angles(0, 0, math.pi)
	TweenService:Create(state.giant.root, TweenInfo.new(time), { CFrame = frame }):Play()
end

function Sky.start(ctx)
	local giant = Figures.tall("warden", CFrame.new(30, 4, 30), ctx.folder)
	giant.root.Anchored = true
	giant.model:ScaleTo(6)
	local glow = Instance.new("PointLight") -- különben az éjszakai égen nem látszana az arca
	glow.Color = rgb(190, 170, 255)
	glow.Range = 45
	glow.Brightness = 2.5
	glow.Parent = giant.head
	giant.model:PivotTo(CFrame.new(30, HIDDEN, 30) * CFrame.Angles(0, 0, math.pi))
	ctx.state = { giant = giant, nextCall = os.clock() + 4, from = 0, till = 0, calling = false, grace = Config.Sky.Grace, call = Config.Sky.Call, low = LOW }
	workspace:SetAttribute("Sky", true)
end

function Sky.step(ctx, dt)
	local state, now = ctx.state, os.clock()
	if not state.calling and now >= state.nextCall then
		state.calling = true
		state.from = now + state.grace
		state.till = state.from + state.call
		state.below = state.twisted and (state.first or math.random() < 0.5)
		state.first = false
		if not state.below then
			moveGiant(state, state.low, state.grace)
		end
		ctx.sound(if state.below then "Below" else "Call")
		ctx.toast(if state.below then "IT'S UNDER US! LOOK UP!" else "LOOK AT THE GROUND!", "danger")
	elseif state.calling and now >= state.till then
		state.calling = false
		state.nextCall = now + Config.Sky.Every + math.random() * 3
		moveGiant(state, HIDDEN, 1.5)
		ctx.sound("Tick")
		ctx.toast("It's gone. For now.", "good")
	end
	for _, person in ctx.living() do
		local safe = person.player:GetAttribute("Look") == (if state.below then "up" else "down")
		if state.calling then
			ctx.setGoal(person.player, if safe then "Good. Keep looking there." elseif state.below then "LOOK UP AT THE SKY!" else "LOOK AT THE GROUND!")
		else
			ctx.setGoal(person.player, "Collect letters. Listen for it.")
		end
		if state.calling and now >= state.from and not safe then
			ctx.fill(person, dt, Config.Sky.Patience, if state.below then "You looked down." else "You looked up.")
		else
			ctx.drain(person, dt)
		end
	end
end

function Sky.twist(ctx)
	ctx.state.twisted = true
	ctx.state.first = true
	ctx.state.grace = Config.Sky.GraceTwist
	ctx.state.call = Config.Sky.CallTwist
	ctx.state.low = LOWER
end

function Sky.finish(ctx)
	ctx.state.giant.model:Destroy()
	workspace:SetAttribute("Sky", nil)
end

-------------------------------------------------------------------------------
-- 7. Számold meg a szomszédokat
-------------------------------------------------------------------------------

local Count = {
	Id = "count",
	Title = "COUNT YOUR NEIGHBOURS",
	Hint = "Count everyone around the tower. Stand on the right number.",
	Twist = "DON'T COUNT THE ONE WITHOUT A FACE",
	Duration = Config.Count.Duration,
	Clock = 18.3,
}

Count.join = noteJoin

local function park(figure)
	figure.model:PivotTo(CFrame.new(0, -60, 0))
end

local function askCount(ctx)
	local state = ctx.state
	local count = math.random(math.min(Config.Count.Fewest, #state.pool), #state.pool)
	-- Előbb oda álljanak, ahol épp nincs játékos.
	local places, taken = {}, {}
	for _, place in shuffled(12) do
		local angle = place / 12 * math.pi * 2
		local spot = Vector3.new(math.cos(angle) * 13, 0, math.sin(angle) * 13)
		local _, distance = nearest(ctx, spot)
		table.insert(if distance > 4 then places else taken, spot)
	end
	for _, spot in taken do
		table.insert(places, spot)
	end
	local shown = {}
	for index, figure in state.pool do
		if index <= count then
			table.insert(shown, figure)
		else
			park(figure)
		end
	end
	if state.twisted and state.faceless then
		table.insert(shown, state.faceless)
	end
	for index, figure in shown do
		local spot = places[index] + Vector3.new(0, 0.32 + figure.humanoid.HipHeight + figure.root.Size.Y / 2, 0)
		figure.model:PivotTo(CFrame.lookAt(spot, spot + Vector3.new(spot.X, 0, spot.Z)))
	end
	state.answer = count
	-- A csavar után mindig ott a csapda is: eggyel több, mint a jó szám.
	local lowest = count - math.random(0, if state.twisted then 1 else 2)
	for index, offset in shuffled(3) do
		state.numbers[index] = lowest + offset - 1
		state.pads[index].text.Text = tostring(state.numbers[index])
	end
	state.open = true
	state.till = os.clock() + Config.Count.Time
	ctx.sound("Knock")
	ctx.toast("How many neighbours are here?", "talk")
end

function Count.start(ctx)
	local state = { joined = {}, pool = {}, pads = {}, numbers = {}, open = false, till = os.clock() + 0.5, answer = 0, twisted = false }
	ctx.state = state
	for index, spot in { Vector3.new(29, 0, 0), Vector3.new(-29, 0, 0), Vector3.new(0, 0, 30) } do
		state.pads[index] = newPad(ctx, spot, rgb(255, 206, 110))
	end
	local names = shuffled(12)
	for index = 1, Config.Count.Pool + 1 do
		local tell = if index > Config.Count.Pool then "faceless" else nil
		local figure = Figures.neighbour(names[index], tell, CFrame.new(0, 0, 13), ctx.folder)
		if figure then
			figure.root.Anchored = true
			figure.prompt.Enabled = false
			Walker.new(figure, true) -- csak az álló mozdulat miatt
			park(figure)
			if tell then
				state.faceless = figure
			else
				table.insert(state.pool, figure)
			end
		end
	end
end

function Count.step(ctx, _dt)
	local state, now = ctx.state, os.clock()
	if #state.pool < 3 then
		ctx.allDone = true -- a karakterek nem töltődtek be: ne legyen megoldhatatlan
		return
	end
	if state.open then
		for _, person in ctx.living() do
			local pad = padAt(state.pads, person.root.Position)
			ctx.setGoal(person.player, seconds(state.till - now) .. " - " .. (if pad then "Your answer: " .. state.numbers[pad] else "Count, then stand on the number"))
		end
	end
	if now < state.till then
		return
	end
	if state.open then
		state.open = false
		state.till = now + Config.Count.Rest
		local words = "There were " .. state.answer .. "."
		for _, person in ctx.living() do
			local pad = padAt(state.pads, person.root.Position)
			if pad and state.numbers[pad] == state.answer then
				ctx.sound("Good", person.player)
				ctx.toast(words .. " You're one of us.", "good", person.player)
			elseif not excused(ctx, person, Config.Count.Time * 0.7) then
				ctx.catch(person, words .. (if pad then " You said " .. state.numbers[pad] .. "." else " You didn't answer."))
			end
			ctx.setGoal(person.player, words)
		end
	elseif ctx.timeLeft < Config.Count.Time then
		ctx.allDone = true
	else
		askCount(ctx)
	end
end

function Count.twist(ctx)
	ctx.state.twisted = true -- a következő kérdéstől
end

function Count.finish(ctx)
	clearPads(ctx.state.pads)
	for _, figure in ctx.state.pool do
		figure.model:Destroy()
	end
	if ctx.state.faceless then
		ctx.state.faceless.model:Destroy()
	end
end

-------------------------------------------------------------------------------
-- 8. Mindig ints vissza
-------------------------------------------------------------------------------

local Wave = {
	Id = "wave",
	Warden = true,
	Title = "ALWAYS WAVE BACK",
	Hint = "If the man waves, wave back. Every time you don't, he gets closer.",
	Twist = "NEVER WAVE AT THE WARDEN",
	Duration = Config.Wave.Duration,
	Clock = 17.9,
}

local WAVE_ANIMATION = "rbxassetid://507770239" -- a Roblox saját integetése

local function animateWave(humanoid: Humanoid)
	local ok, problem = pcall(function()
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = humanoid
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = WAVE_ANIMATION
		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		track:Play()
	end)
	if not ok then
		warn("[Wave] Az integetés nem játszható le:", problem)
	end
end

-- A játékos elé, a megadott távolságra; a házakon és a tornyon kívül.
local function inFront(person, far: number): Vector3
	local position, look = person.root.Position, person.root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local best, bestGap = position, math.huge
	for turn = 0, 7 do
		-- Előbb egyenesen, aztán egyre oldalabbra próbálja.
		local angle = math.ceil(turn / 2) * math.rad(45) * (if turn % 2 == 0 then 1 else -1)
		local x = flat.X * math.cos(angle) - flat.Z * math.sin(angle)
		local z = flat.X * math.sin(angle) + flat.Z * math.cos(angle)
		local wanted = position + Vector3.new(x, 0, z) * far
		local spot = Vector3.new(math.clamp(wanted.X, -49, 49), 0, math.clamp(wanted.Z, -49, 49))
		local middle = (spot + position) * 0.5
		local free = Vector3.new(spot.X, 0, spot.Z).Magnitude > 10 and Vector3.new(middle.X, 0, middle.Z).Magnitude > 8
		local gap = flatDistance(spot, wanted) + (if free then 0 else 100)
		if gap < bestGap then
			best, bestGap = spot, gap
		end
		if gap < 1 then
			break
		end
	end
	return best
end

function Wave.start(ctx)
	ctx.state = { misses = {}, asked = {}, answered = {}, figures = {}, open = false, till = os.clock() + 3, warden = false, twisted = false, window = Config.Wave.Window }
	workspace:SetAttribute("CanWave", true)
end

local function clearWavers(state)
	for _, figure in state.figures do
		figure.model:Destroy()
	end
	state.figures = {}
end

local function startWave(ctx)
	local state = ctx.state
	-- Egyszerre mindenkinek ugyanaz integet, így nem zavaró, ha többen állnak egymás mellett.
	state.warden = state.twisted and (state.first or math.random() < Config.Wave.WardenChance)
	state.first = false
	state.asked, state.answered = {}, {}
	state.open = true
	state.till = os.clock() + state.window
	for _, person in ctx.living() do
		if not ctx.protected(person) then
			local misses = state.misses[person.player] or 0
			local spot = inFront(person, Config.Wave.Far - misses * 9)
			local here = person.root.Position
			local face = CFrame.lookAt(Vector3.new(spot.X, 3, spot.Z), Vector3.new(here.X, 3, here.Z))
			local figure = if state.warden then Figures.tall("warden", face, ctx.folder) else Figures.neighbour(2, "faceless", face, ctx.folder)
			if figure then
				figure.root.Anchored = true
				local height = if state.warden then 4.1 else 0.1 + figure.humanoid.HipHeight + figure.root.Size.Y / 2
				figure.model:PivotTo(face + Vector3.new(0, height - 3, 0))
				if figure.prompt then
					figure.prompt.Enabled = false
					figure.humanoid.DisplayName = "???"
					animateWave(figure.humanoid)
				end
				table.insert(state.figures, figure)
				state.asked[person.player] = true
				person.player:SetAttribute("Waving", true)
				ctx.setGoal(person.player, "Someone is waving at you")
				ctx.toast("SOMEONE IS WAVING", "danger", person.player)
				ctx.sound("Call", person.player)
			end
		end
	end
end

function Wave.act(ctx, person)
	local state, player = ctx.state, person.player
	if not state.open or not state.asked[player] or state.answered[player] then
		return
	end
	state.answered[player] = true
	player:SetAttribute("Waving", false)
	animateWave(person.humanoid)
	if state.warden then
		ctx.catch(person, "You waved at the Warden.")
	else
		ctx.sound("Good", player)
		ctx.setGoal(player, "Good. He's happy.")
	end
end

function Wave.step(ctx, _dt)
	local state, now = ctx.state, os.clock()
	if now < state.till then
		return
	end
	if not state.open then
		if ctx.timeLeft > state.window + 1 then
			startWave(ctx)
		end
		return
	end
	state.open = false
	state.till = now + Config.Wave.Rest + math.random() * 3
	clearWavers(state)
	for _, person in ctx.living() do
		local player = person.player
		player:SetAttribute("Waving", false)
		if state.asked[player] and not state.answered[player] and not state.warden then
			local misses = (state.misses[player] or 0) + 1
			state.misses[player] = misses
			ctx.setDanger(person, misses / Config.Wave.Misses)
			ctx.guilty(person, 6)
			if misses >= Config.Wave.Misses then
				ctx.catch(person, "You didn't wave back.")
			else
				ctx.toast("He's one house closer.", "danger", player)
				ctx.setGoal(player, "He's one house closer")
			end
		else
			ctx.setGoal(player, "Keep an eye on the street")
		end
	end
end

function Wave.twist(ctx)
	ctx.state.twisted = true
	ctx.state.first = true
	ctx.state.window = Config.Wave.WindowTwist
end

function Wave.finish(ctx)
	clearWavers(ctx.state)
	workspace:SetAttribute("CanWave", nil)
	for player in ctx.state.asked do
		player:SetAttribute("Waving", false)
	end
end

-------------------------------------------------------------------------------
-- 9. Minden hazugságtól kisebb leszel
-------------------------------------------------------------------------------

local Lies = {
	Id = "lies",
	Warden = true,
	Title = "LIES MAKE YOU SMALLER",
	Hint = "Is it true? Go and look, then stand on TRUE or LIE.",
	Twist = "HE EATS THE SMALL ONES",
	Duration = Config.Lies.Duration,
	Clock = 17.8,
}

Lies.join = noteJoin

-- A házszám sorrendjében: ugyanaz, mint a Map.DoorColors
local COLORS = { "red", "blue", "yellow", "green", "purple", "orange", "teal", "pink", "white", "black" }
local FACTS = {
	{ "The tower clock is stuck at eight.", true },
	{ "The tower clock is stuck at nine.", false },
	{ "There are ten houses in this town.", true },
	{ "There are twelve houses in this town.", false },
	{ "Every house has a mailbox.", true },
	{ "No house has a chimney.", false },
}

local function newStatement(state): (string, boolean)
	for _ = 1, 20 do
		local text, truth
		if math.random() < 0.7 then
			local house = math.random(#COLORS)
			local color = house
			truth = math.random() < 0.5
			if not truth then
				color = (house + math.random(#COLORS - 1) - 1) % #COLORS + 1
			end
			text = "House " .. house .. " has a " .. COLORS[color] .. " door."
		else
			local fact = pick(FACTS)
			text, truth = fact[1], fact[2]
		end
		if not state.used[text] then
			state.used[text] = true
			return text, truth
		end
	end
	return "There are ten houses in this town.", true
end

function Lies.start(ctx)
	local state = { joined = {}, lies = {}, sized = {}, used = {}, pads = {}, open = false, till = os.clock() + 0.5, truth = true, text = "", goal = nil }
	ctx.state = state
	state.pads[1] = newPad(ctx, Vector3.new(29, 0, 0), rgb(130, 226, 150))
	state.pads[2] = newPad(ctx, Vector3.new(-29, 0, 0), rgb(255, 110, 116))
	state.pads[1].text.Text = "TRUE"
	state.pads[2].text.Text = "LIE"
end

local function shrink(ctx, person)
	local state, player = ctx.state, person.player
	local lies = (state.lies[player] or 0) + 1
	state.lies[player] = lies
	if lies > #Config.Lies.Sizes then
		ctx.catch(person, "One lie too many.")
		return
	end
	local character = player.Character
	if not state.sized[player] or state.sized[player].character ~= character then
		state.sized[player] = { character = character, humanoid = person.humanoid, scale = character:GetScale(), speed = person.humanoid.WalkSpeed }
	end
	character:ScaleTo(state.sized[player].scale * Config.Lies.Sizes[lies])
	person.humanoid.WalkSpeed = Config.Lies.Speeds[lies]
	ctx.sound("Knock", player)
	ctx.toast("Wrong. You're getting smaller.", "danger", player)
end

local function hunt(ctx)
	local state, warden = ctx.state, ctx.state.warden
	local target, distance = nearest(ctx, warden.root.Position, function(person)
		return (state.lies[person.player] or 0) > 0 and not ctx.protected(person)
	end)
	if target then
		state.goal = nil
		warden:goTo(target.root.Position, Config.Lies.WardenSpeed)
		if distance < Config.Lies.CatchDistance then
			ctx.catch(target, "He eats the small ones.")
		end
	else
		state.goal = state.goal or pick(ctx.map.walkPoints)
		if warden:goTo(state.goal, Config.Lies.WardenSpeed) then
			state.goal = nil
		end
	end
end

function Lies.step(ctx, _dt)
	local state, now = ctx.state, os.clock()
	if state.warden then
		hunt(ctx)
	end
	for _, person in ctx.living() do
		if (state.lies[person.player] or 0) > 0 then
			ctx.guilty(person, 0.5)
		end
	end
	if state.open then
		for _, person in ctx.living() do
			ctx.setGoal(person.player, seconds(state.till - now) .. " - " .. state.text)
		end
	end
	if now < state.till then
		return
	end
	if state.open then
		state.open = false
		state.till = now + Config.Lies.Rest
		local words = if state.truth then "It was true." else "It was a lie."
		local right = if state.truth then 1 else 2
		for _, person in ctx.living() do
			ctx.setGoal(person.player, words)
			if padAt(state.pads, person.root.Position) == right then
				ctx.sound("Good", person.player)
				ctx.toast(words .. " You were right.", "good", person.player)
			elseif not excused(ctx, person, Config.Lies.Time * 0.7) then
				shrink(ctx, person)
			end
		end
	elseif ctx.timeLeft < Config.Lies.Time then
		ctx.allDone = true
	else
		state.text, state.truth = newStatement(state)
		state.open = true
		state.till = now + Config.Lies.Time
		ctx.map.setBoards(state.text)
		ctx.sound("Bell")
		ctx.toast(state.text, "talk")
	end
end

function Lies.twist(ctx)
	ctx.state.warden = Walker.new(Figures.tall("warden", CFrame.new(farPoint(ctx)), ctx.folder), false)
	workspace:SetAttribute("Hunter", "Warden")
end

function Lies.finish(ctx)
	if ctx.state.warden then
		ctx.state.warden:destroy()
	end
	workspace:SetAttribute("Hunter", nil)
	for _, sized in ctx.state.sized do
		if sized.character.Parent then
			sized.character:ScaleTo(sized.scale)
			sized.humanoid.WalkSpeed = sized.speed
		end
	end
	clearPads(ctx.state.pads)
end

-------------------------------------------------------------------------------
-- 10. Soha a fekete ajtónál
-------------------------------------------------------------------------------

local Doors = {
	Id = "doors",
	Title = "NEVER THE BLACK DOOR",
	Hint = "When the bell rings, stand at a door. Never a black one.",
	Twist = "THE DOORS CHANGE BEFORE THE BELL",
	Duration = Config.Doors.Duration,
	Clock = 20.2,
}

Doors.join = noteJoin

-- Három fekete ajtó sosem kerül egymás mellé, így a szomszédos házak egyike mindig menedék.
local function paintBlack(ctx, count: number)
	local total = #ctx.map.houses
	local black = {}
	for _, index in shuffled(total) do
		if count == 0 then
			break
		end
		black[index] = true
		local crowded = false
		for start = index - 2, index do
			local run = 0
			for step = 0, 2 do
				if black[(start + step - 1) % total + 1] then
					run += 1
				end
			end
			crowded = crowded or run == 3
		end
		if crowded then
			black[index] = nil
		else
			count -= 1
		end
	end
	local others = shuffled(total - 1)
	local order = {}
	for index = 1, total do
		order[index] = if black[index] then total else others[(index - 1) % #others + 1]
	end
	ctx.map.paintDoors(order)
	ctx.state.black = black
end

local function doorAt(ctx, position: Vector3): number?
	for index, house in ctx.map.houses do
		if flatDistance(house.front, position) < Config.Doors.Radius then
			return index
		end
	end
	return nil
end

function Doors.start(ctx)
	ctx.state = { joined = {}, black = {}, night = 0, open = false, till = os.clock() + 0.5, twisted = false, changed = false }
end

function Doors.step(ctx, _dt)
	local state, now = ctx.state, os.clock()
	if state.open then
		if state.twisted and not state.changed and now >= state.till - Config.Doors.Change then
			state.changed = true
			paintBlack(ctx, state.count)
			ctx.sound("Lamp")
			ctx.toast("THE DOORS CHANGED!", "danger")
		end
		for _, person in ctx.living() do
			local door = doorAt(ctx, person.root.Position)
			local words = if not door then "Find a door" elseif state.black[door] then "NOT THIS DOOR!" else "This door is safe... for now"
			ctx.setGoal(person.player, seconds(state.till - now) .. " - " .. words)
		end
	end
	if now < state.till then
		return
	end
	if state.open then
		state.open = false
		state.till = now + Config.Doors.Rest
		ctx.sound("Bell")
		for _, person in ctx.living() do
			local door = doorAt(ctx, person.root.Position)
			if door and not state.black[door] then
				ctx.setGoal(person.player, "You made it through the night")
				ctx.toast("Good night.", "good", person.player)
			elseif not excused(ctx, person, Config.Doors.Time * 0.7) then
				ctx.catch(person, if door then "You slept behind the black door." else "The bell rang, and you were outside.")
			end
		end
	elseif ctx.timeLeft < Config.Doors.Time then
		ctx.allDone = true
	else
		state.night += 1
		state.count = math.min(Config.Doors.Black + state.night - 1, Config.Doors.BlackMost)
		state.open, state.changed = true, false
		state.till = now + Config.Doors.Time
		paintBlack(ctx, state.count)
		ctx.toast("Night is coming. Find a door!", "talk")
	end
end

function Doors.twist(ctx)
	ctx.state.twisted = true
	ctx.state.changed = true -- az éppen futó éjszakában még nem
end

function Doors.finish(ctx)
	local order = {}
	for index in ctx.map.houses do
		order[index] = index
	end
	ctx.map.paintDoors(order)
end

return { Sky, Count, Wave, Lies, Doors }
