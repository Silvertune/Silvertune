--!nonstrict
-- Az öt szabály. Mindegyik ugyanazt a felületet adja a Main szkriptnek:
--   Title, Hint, Twist (a csavar felirata), Duration, Clock (napszak),
--   TwistAt (a kör hányad részénél jön a csavar; alapból 0.45)
--   start(ctx), step(ctx, dt), twist(ctx), finish(ctx), join(ctx, p): p menet közben szállt be (elhagyható)
--   JoinTime: legalább ennyi hátralévő időnél lehet még beszállni (alapból Config.JoinTime)
-- ctx: map, living(), fill(p, dt, idő, ok), drain(p, dt), catch(p, ok), toast(...), sound(...),
--      setGoal(p, szöveg), protected(p): most érkezett, még nem bántható,
--      timeLeft: a körből hátralévő idő, folder (ide kerülnek a kör végén törlendő szereplők)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Figures = require(script.Parent:WaitForChild("Figures"))
local Walker = require(script.Parent:WaitForChild("Walker"))

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function pick(list)
	return list[math.random(#list)]
end

local function shuffled(count: number): { number }
	local order = {}
	for index = 1, count do
		order[index] = index
	end
	for index = count, 2, -1 do
		local other = math.random(index)
		order[index], order[other] = order[other], order[index]
	end
	return order
end

-- A legközelebbi élő játékos, akire a feltétel igaz.
local function nearest(ctx, position: Vector3, accept)
	local best, distance = nil, math.huge
	for _, person in ctx.living() do
		local far = flatDistance(person.root.Position, position)
		if far < distance and (not accept or accept(person)) then
			best, distance = person, far
		end
	end
	return best, distance
end

-- Messze kezd mindenkitől, hogy ne a játékosok nyakába érkezzen.
local function farPoint(ctx): Vector3
	local best, bestDistance = ctx.map.walkPoints[1], -1
	for _ = 1, 8 do
		local point = pick(ctx.map.walkPoints)
		local _, distance = nearest(ctx, point)
		if distance > bestDistance and distance < math.huge then
			best, bestDistance = point, distance
		end
	end
	return best
end

-------------------------------------------------------------------------------
-- 1. Tilos megállni
-------------------------------------------------------------------------------

local Stop = {
	Id = "stop",
	Title = "NEVER STAND STILL",
	Hint = "Keep walking. If you stop, it finds you.",
	Twist = "WHEN THE BELL RINGS: FREEZE",
	Duration = Config.Stop.Duration,
	Clock = 17.7,
}

function Stop.start(ctx)
	ctx.state = { last = {}, speed = {}, freezeUntil = 0, freezeFrom = 0, nextFreeze = math.huge }
end

function Stop.step(ctx, dt)
	local state, now = ctx.state, os.clock()
	if now >= state.nextFreeze then
		state.freezeFrom = now + 1 -- ennyi ideje van mindenkinek lefékezni
		state.freezeUntil = state.freezeFrom + Config.Stop.FreezeTime
		state.nextFreeze = state.freezeUntil + Config.Stop.FreezeEvery + math.random() * 4
		workspace:SetAttribute("Freeze", true)
		ctx.sound("Bell")
		ctx.toast("FREEZE!", "danger")
	end
	local freezing = now < state.freezeUntil
	if not freezing and workspace:GetAttribute("Freeze") then
		workspace:SetAttribute("Freeze", false)
		ctx.sound("Tick")
		ctx.toast("KEEP WALKING!", "good")
		state.restAt = now + 1
	end
	for _, person in ctx.living() do
		local position = person.root.Position
		local last = state.last[person.player] or position
		state.last[person.player] = position
		-- Akadozó internetnél a hely néha nagyot ugrik; a felső korlát miatt ez nem számít futásnak.
		local now_speed = math.min(flatDistance(position, last) / dt, 20)
		local speed = (state.speed[person.player] or 16) * 0.6 + now_speed * 0.4
		state.speed[person.player] = speed
		if freezing then
			if now > state.freezeFrom and speed > 3 then
				ctx.fill(person, dt, 0.5, "You moved while the bell was ringing.")
			elseif now > state.freezeFrom then
				ctx.drain(person, dt)
			end
		elseif speed < Config.Stop.SlowSpeed and now > (state.restAt or 0) then
			ctx.fill(person, dt, Config.Stop.Patience, "You stood still.")
		else
			ctx.drain(person, dt)
		end
	end
end

function Stop.twist(ctx)
	ctx.state.nextFreeze = os.clock() + 3
end

function Stop.finish(_ctx)
	workspace:SetAttribute("Freeze", false)
end

-------------------------------------------------------------------------------
-- 2. Este 8 után nincs árnyékod: maradj a sötétben
-------------------------------------------------------------------------------

local Shadow = {
	Id = "shadow",
	Title = "NO SHADOWS AFTER 8 PM",
	Hint = "Stay out of the light. Red lamps are about to turn on.",
	Twist = "THE TOWN IS WAKING UP: MORE LAMPS",
	Duration = Config.Shadow.Duration,
	Clock = 21,
}

local function chooseLamps(ctx, count: number)
	local chosen = {}
	local order = shuffled(#ctx.map.lamps)
	for index = 1, count do
		chosen[order[index]] = true
	end
	return chosen
end

function Shadow.start(ctx)
	local state = { on = {}, coming = nil, count = Config.Shadow.LampsOn, every = Config.Shadow.Change, speed = Config.Shadow.WardenSpeed }
	ctx.state = state
	for _, lamp in ctx.map.lamps do
		ctx.map.setLamp(lamp, "off", true)
	end
	state.changeAt = os.clock()
	local figure = Figures.tall("warden", CFrame.new(farPoint(ctx)), ctx.folder)
	state.warden = Walker.new(figure, false)
	workspace:SetAttribute("Hunter", "Warden")
end

function Shadow.step(ctx, dt)
	local state, now = ctx.state, os.clock()
	if state.coming and now >= state.lightAt then
		state.on, state.coming = state.coming, nil
		for index, lamp in ctx.map.lamps do
			ctx.map.setLamp(lamp, if state.on[index] then "on" else "off", true)
		end
		state.changeAt = now + state.every
		ctx.sound("Lamp")
	elseif not state.coming and now >= state.changeAt then
		state.coming = chooseLamps(ctx, state.count)
		state.lightAt = now + Config.Shadow.Warning
		for index, lamp in ctx.map.lamps do
			if state.coming[index] and not state.on[index] then
				ctx.map.setLamp(lamp, "warn", true)
			end
		end
	end

	local warden = state.warden
	local target = nearest(ctx, warden.root.Position)
	if target then
		warden:goTo(target.root.Position, state.speed)
	else
		warden:stop()
	end

	for _, person in ctx.living() do
		local lit = flatDistance(person.root.Position, warden.root.Position) < Config.Shadow.LightRadius - 2
		local reason = "The Warden's lantern found your shadow."
		if not lit then
			for index, lamp in ctx.map.lamps do
				if state.on[index] and flatDistance(person.root.Position, lamp.position) < Config.Shadow.LightRadius then
					lit = true
					reason = "The lamp saw your shadow."
					break
				end
			end
		end
		if lit then
			ctx.fill(person, dt, Config.Shadow.Patience, reason)
		else
			ctx.drain(person, dt)
		end
	end
end

function Shadow.twist(ctx)
	ctx.state.count = Config.Shadow.LampsOnTwist
	ctx.state.every = Config.Shadow.ChangeTwist
	ctx.state.speed = Config.Shadow.WardenSpeedTwist
	ctx.state.changeAt = os.clock()
end

function Shadow.finish(ctx)
	ctx.state.warden:destroy()
	workspace:SetAttribute("Hunter", nil)
	for _, lamp in ctx.map.lamps do
		ctx.map.setLamp(lamp, "on", false)
	end
end

-------------------------------------------------------------------------------
-- 3. Mindenki mosolyog
-------------------------------------------------------------------------------

local Smile = {
	Id = "smile",
	Title = "EVERYONE MUST SMILE",
	Hint = "Smile when it comes close. You can't smile forever.",
	Twist = "THERE ARE TWO OF THEM",
	Duration = Config.Smile.Duration,
	Clock = 17.4,
}

local function addSmiler(ctx)
	local figure = Figures.tall("smile", CFrame.new(farPoint(ctx)), ctx.folder)
	table.insert(ctx.state.smilers, { walker = Walker.new(figure, false), goal = nil, follow = nil, untilTime = 0 })
end

function Smile.start(ctx)
	ctx.state = { smilers = {}, energy = {} }
	addSmiler(ctx)
	workspace:SetAttribute("Hunter", "Smiler")
	workspace:SetAttribute("CanSmile", true)
end

function Smile.step(ctx, dt)
	local state, now = ctx.state, os.clock()
	for _, smiler in state.smilers do
		-- Felváltva egy játékost követ, aztán elsétál egy távoli pontra.
		if now > smiler.untilTime then
			smiler.untilTime = now + 5 + math.random() * 4
			local living = ctx.living()
			if smiler.follow == nil and #living > 0 then
				smiler.follow = pick(living).player
			else
				smiler.follow = nil
				smiler.goal = farPoint(ctx)
			end
		end
		local goal = smiler.goal
		if smiler.follow then
			for _, person in ctx.living() do
				if person.player == smiler.follow then
					goal = person.root.Position
				end
			end
		end
		if goal then
			smiler.walker:goTo(goal, Config.Smile.Speed)
		end
	end

	for _, person in ctx.living() do
		local player = person.player
		local energy = state.energy[player] or 1
		local smiling = player:GetAttribute("Smile") == true
		energy = math.clamp(energy + (if smiling then -dt / Config.Smile.Energy else dt / Config.Smile.Recover), 0, 1)
		if smiling and energy <= 0 then
			player:SetAttribute("Smile", false)
			smiling = false
			ctx.toast("Your face hurts. Rest it.", "danger", player)
		end
		state.energy[player] = energy
		player:SetAttribute("SmileEnergy", math.floor(energy * 20 + 0.5) / 20)

		local watched = false
		for _, smiler in state.smilers do
			watched = watched or smiler.walker:distance(person.root.Position) < Config.Smile.Radius
		end
		player:SetAttribute("Watched", watched)
		if watched and not smiling then
			ctx.fill(person, dt, Config.Smile.Patience, "You weren't smiling.")
		else
			ctx.drain(person, dt)
		end
	end
end

function Smile.twist(ctx)
	addSmiler(ctx)
end

function Smile.finish(ctx)
	for _, smiler in ctx.state.smilers do
		smiler.walker:destroy()
	end
	workspace:SetAttribute("Hunter", nil)
	workspace:SetAttribute("CanSmile", false)
end

-------------------------------------------------------------------------------
-- 4. Tilos kétszer kopogni ugyanott
-------------------------------------------------------------------------------

local Knock = {
	Id = "knock",
	Title = "NEVER KNOCK TWICE",
	Hint = "Knock on " .. Config.Knock.Needed .. " different doors. Remember which ones.",
	Twist = "THE DOORS HAVE CHANGED",
	Duration = Config.Knock.Duration,
	TwistAt = Config.Knock.TwistAt,
	Clock = 18.1,
}

local ANSWERS = { "Not today, dear.", "...who is it?", "Leave it on the step.", "You again? No. Someone else.", "We're all smiling in here.", "Shhh. It's listening.", "Wrong house. Lucky you.", "Don't come back." }

local function doorsNeeded(ctx, player: Player): number
	return ctx.state.needed[player] or Config.Knock.Needed
end

local function showDoors(ctx, player: Player)
	local count, needed = ctx.state.count[player] or 0, doorsNeeded(ctx, player)
	ctx.setGoal(player, if count >= needed then "Done. Now don't touch anything." else "Doors: " .. count .. " / " .. needed)
end

-- Aki később jött, annak arányosan kevesebb ajtó jut.
function Knock.join(ctx, person)
	local share = ctx.timeLeft / Config.Knock.Duration
	ctx.state.needed[person.player] = math.clamp(math.ceil(Config.Knock.Needed * share), 1, Config.Knock.Needed)
	showDoors(ctx, person.player)
end

function Knock.start(ctx)
	local state = { visited = {}, count = {}, needed = {}, connections = {} }
	ctx.state = state
	for _, person in ctx.living() do
		showDoors(ctx, person.player)
	end
	for index, house in ctx.map.houses do
		house.prompt.HoldDuration = Config.Knock.HoldTime
		house.prompt.Enabled = true
		table.insert(state.connections, house.prompt.Triggered:Connect(function(player)
			local person = ctx.find(player)
			if not person or flatDistance(person.root.Position, house.front) > 16 then
				return
			end
			local visited = state.visited[player] or {}
			state.visited[player] = visited
			ctx.sound("Knock", player)
			if visited[index] then
				ctx.catch(person, "You knocked on the same door twice.")
				return
			end
			visited[index] = true
			local count = (state.count[player] or 0) + 1
			state.count[player] = count
			showDoors(ctx, player)
			ctx.toast("\"" .. pick(ANSWERS) .. "\"", "talk", player)
		end))
	end
end

function Knock.step(ctx, _dt)
	local allDone = true
	for _, person in ctx.living() do
		allDone = allDone and (ctx.state.count[person.player] or 0) >= doorsNeeded(ctx, person.player)
	end
	ctx.allDone = allDone
end

function Knock.twist(ctx)
	-- A színek és a házszámok helyet cserélnek; ami számít, az a ház helye.
	ctx.map.paintDoors(shuffled(#ctx.map.houses))
	ctx.sound("Lamp")
end

function Knock.finish(ctx)
	for _, connection in ctx.state.connections do
		connection:Disconnect()
	end
	for _, house in ctx.map.houses do
		house.prompt.Enabled = false
	end
	for _, person in ctx.living() do
		if (ctx.state.count[person.player] or 0) < doorsNeeded(ctx, person.player) then
			ctx.catch(person, "You didn't finish your rounds.")
		end
	end
	local order = {}
	for index in ctx.map.houses do
		order[index] = index
	end
	ctx.map.paintDoors(order)
end

-------------------------------------------------------------------------------
-- 5. Az egyik szomszéd nem ember
-------------------------------------------------------------------------------

local Neighbour = {
	Id = "neighbour",
	Title = "ONE NEIGHBOUR ISN'T HUMAN",
	Hint = "Find it and point at it. If you're wrong, you're next.",
	Twist = "IT KNOWS YOU'RE LOOKING",
	Duration = Config.Neighbour.Duration,
	TwistAt = Config.Neighbour.TwistAt,
	JoinTime = Config.Neighbour.JoinTime,
	Clock = 17.6,
}

function Neighbour.join(ctx, person)
	ctx.setGoal(person.player, "Find the one that isn't human")
end

function Neighbour.start(ctx)
	local state = { people = {}, found = {}, connections = {}, hunting = false }
	ctx.state = state
	local wrong = math.random(Config.Neighbour.Count)
	local tell = pick(Figures.Tells)
	state.tell = tell
	local names = shuffled(12)
	local places = shuffled(#ctx.map.walkPoints)
	for index = 1, Config.Neighbour.Count do
		local figure = Figures.neighbour(names[index], if index == wrong then tell else nil, CFrame.new(ctx.map.walkPoints[places[index]]), ctx.folder)
		if figure then
			local neighbour = { walker = Walker.new(figure, true), goal = nil, restUntil = 0, figure = figure }
			table.insert(state.people, neighbour)
			if index == wrong then
				state.monster = neighbour
			end
			-- Amíg valaki rámutat, megáll, hogy ne sétáljon ki a gomb alól.
			table.insert(state.connections, figure.prompt.PromptButtonHoldBegan:Connect(function()
				if not state.hunting or neighbour ~= state.monster then
					neighbour.walker:stop()
					neighbour.restUntil = os.clock() + 1.5
				end
			end))
			table.insert(state.connections, figure.prompt.Triggered:Connect(function(player)
				local person = ctx.find(player)
				if not person or state.found[player] or flatDistance(person.root.Position, figure.root.Position) > 16 then
					return
				end
				if index == wrong then
					state.found[player] = true
					ctx.setGoal(player, "You found it. Act normal.")
					ctx.toast("Yes. That one. Don't let it see you smile.", "good", player)
					ctx.sound("Good", player)
				else
					ctx.catch(person, figure.name .. " was human.")
				end
			end))
		end
	end
	for _, person in ctx.living() do
		Neighbour.join(ctx, person)
	end
end

function Neighbour.step(ctx, _dt)
	local state, now = ctx.state, os.clock()
	local allDone = true
	for _, person in ctx.living() do
		allDone = allDone and state.found[person.player] == true
	end
	-- Ha a karakterek nem töltődtek be, a kör ne legyen megoldhatatlan.
	ctx.allDone = allDone or state.monster == nil

	for _, neighbour in state.people do
		local walker = neighbour.walker
		if state.hunting and neighbour == state.monster then
			local target, distance = nearest(ctx, walker.root.Position, function(person)
				return not state.found[person.player] and not ctx.protected(person)
			end)
			if target then
				walker:goTo(target.root.Position, Config.Neighbour.HuntSpeed)
				if distance < Config.Neighbour.CatchDistance then
					ctx.catch(target, "It found you first.")
				end
			else
				walker:stop()
			end
		elseif now > neighbour.restUntil then
			neighbour.goal = neighbour.goal or pick(ctx.map.walkPoints)
			if walker:goTo(neighbour.goal, Config.Neighbour.WalkSpeed) then
				neighbour.goal = nil
				neighbour.restUntil = now + 1 + math.random() * 4
			end
		end
	end
end

function Neighbour.twist(ctx)
	ctx.state.hunting = true
	if ctx.state.monster then
		workspace:SetAttribute("Hunter", ctx.state.monster.figure.model.Name)
	end
end

function Neighbour.finish(ctx)
	local state = ctx.state
	if state.monster then
		for _, person in ctx.living() do
			if not state.found[person.player] then
				ctx.catch(person, "You never found it.")
			end
		end
	end
	for _, connection in state.connections do
		connection:Disconnect()
	end
	for _, neighbour in state.people do
		neighbour.walker:destroy()
	end
	workspace:SetAttribute("Hunter", nil)
end

return { Stop, Shadow, Smile, Knock, Neighbour }
