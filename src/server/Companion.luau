--!nonstrict
-- A lány (NPC): létrehozás, animáció és mozgás.
-- Öt állapota van:
--   Idle   - áll egy helyben
--   Follow - kedvesen követi a legközelebbi játékost
--   Hunt   - üldözi a legközelebbi játékost, és elkapja, ha odaér
--   Patrol - szobáról szobára járkál, és csak akkor üldöz, ha meglát valakit
--   Calm   - megnyugodott (zenedoboz), egy ideig áll, aztán folytatja, amit előtte csinált

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outfit = require(script.Parent:WaitForChild("Outfit"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- A Roblox alap R15 animációi (minden játékban használhatók)
local IDLE_ANIMATION = "rbxassetid://507766388"
local WALK_ANIMATION = "rbxassetid://507777826"

local STEP_INTERVAL = 0.15
local REPLAN_DISTANCE = 3 -- ennyit kell mozdulnia a célnak, hogy új utat tervezzen
local REPLAN_INTERVAL = 1.5 -- ennyi másodpercenként mindenképp újratervez
local WAYPOINT_REACHED = 2.5 -- ilyen közelről számít elértnek egy útpont
local LOOK_AROUND_TIME = 1.2 -- ennyit áll és nézelődik, ha járőrözéskor beér egy szobába
local SEARCH_TIME = 1.5 -- ha szem elől téveszti a célpontot, legalább ennyi ideig keresgél

-- Ezek között járkál járőrözéskor (és üldözéskor, ha mindenki elbújt).
local PATROL_POINTS = {
	Vector3.new(26, 3, -11), -- zeneszoba
	Vector3.new(20, 3, 0), -- folyosó, kelet
	Vector3.new(29, 3, 11), -- konyha
	Vector3.new(0, 3, 0), -- folyosó, közép
	Vector3.new(0, 3, 14), -- előszoba
	Vector3.new(-20, 3, 0), -- folyosó, nyugat
	Vector3.new(-26, 3, -11), -- hálószoba
	Vector3.new(-26, 3, 11), -- nappali
}

local Companion = {}
Companion.__index = Companion

-- Ha a rendes karakter valamiért nem tölthető be, egy egyszerű dobozfigura is megteszi.
local function buildFallbackRig(settings): Model
	local model = Instance.new("Model")

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 4, 1.5)
	root.Color = settings.DressColor
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.6, 1.6, 1.6)
	head.Color = settings.SkinColor
	head.CanCollide = false
	head.Massless = true
	head.CFrame = root.CFrame * CFrame.new(0, 2.8, 0)
	head.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = root

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = 1
	humanoid.Parent = model

	model.PrimaryPart = root
	return model
end

local function buildRig(settings): Model
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = settings.SkinColor
	description.LeftArmColor = settings.SkinColor
	description.RightArmColor = settings.SkinColor
	description.TorsoColor = settings.DressColor
	description.LeftLegColor = settings.LegColor
	description.RightLegColor = settings.LegColor
	-- Karcsú alkat: a rejtett testrészekre épül rá az Outfit, ezek mozgatják.
	description.WidthScale = 0.7
	description.DepthScale = 0.75
	description.HairAccessory = settings.HairAccessory
	description.Face = settings.Face
	description.Shirt = settings.Shirt
	description.Pants = settings.Pants

	local ok, result = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if ok and result and result:FindFirstChildOfClass("Humanoid") and result:FindFirstChild("HumanoidRootPart") then
		return result
	end

	warn("[Companion] A karakter betöltése nem sikerült, dobozfigurát használok:", result)
	return buildFallbackRig(settings)
end

-- look: Config.Companion (Lumi, alap) vagy Config.Theo
function Companion.new(startCFrame: CFrame, parent: Instance, look)
	local settings = look or Config.Companion
	local self = setmetatable({}, Companion)

	local model = buildRig(settings)
	model.Name = settings.Name

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.DisplayName = settings.Name

	-- A gyári "Animate" szkript csak játékos-karakteren fut, itt magunk animálunk.
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end

	-- Előbb a méret, utána a ruha: így a formák nem nyúlnak meg kétszer.
	if settings.Scale then
		model:ScaleTo(settings.Scale)
	end
	if settings == Config.Theo then
		Outfit.theo(model, settings)
	elseif settings.BuiltInLook then
		Outfit.lumi(model, settings)
	end

	model:PivotTo(startCFrame)
	model.Parent = parent

	-- A szerver mozgassa, ne egy közeli játékos gépe (különben csalható lenne).
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	self.model = model
	self.humanoid = humanoid
	self.root = root
	self.mode = "Idle"
	self.calmUntil = 0
	self.route = nil -- az éppen követett útvonal
	self.routeIndex = 2
	self.routeGoal = nil :: Vector3?
	self.routeTime = 0
	self.searchUntil = 0
	self.lookUntil = 0
	self.lastKnown = nil :: Vector3? -- itt látta utoljára, akit üldözött
	self.calmNext = "Hunt" -- ezt folytatja, ha lejár a nyugalom
	self.patrolIndex = 1
	self.huntSpeed = Config.HuntSpeed
	self.isSafe = nil :: ((Vector3) -> boolean)? -- ahol ez igaz, ott nem bánthat senkit
	self.chaseTarget = nil :: Player?
	self.lastSeen = 0
	self.onSpot = nil :: ((Player) -> ())?
	self.alive = true
	self.onCatch = nil :: ((Player) -> ())?
	self.path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 5,
		AgentCanJump = false,
	})

	self:_setupAnimations()

	task.spawn(function()
		while self.alive do
			self:_step()
			task.wait(STEP_INTERVAL)
		end
	end)

	return self
end

function Companion:_setupAnimations()
	local humanoid: Humanoid = self.humanoid
	local model: Model = self.model
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	local function load(id: string, priority: Enum.AnimationPriority): AnimationTrack?
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return (animator :: Animator):LoadAnimation(animation)
		end)
		if ok and track then
			track.Priority = priority
			track.Looped = true
			return track
		end
		return nil
	end

	local idle = load(IDLE_ANIMATION, Enum.AnimationPriority.Idle)
	local walk = load(WALK_ANIMATION, Enum.AnimationPriority.Movement)
	if idle then
		idle:Play()
	end

	humanoid.Running:Connect(function(speed)
		if not walk then
			return
		end
		if speed > 0.5 then
			-- A lépések üteme a sebességhez és a testmérethez igazodik, hogy ne csússzon a lába.
			if not walk.IsPlaying then
				walk:Play(0.2)
			end
			walk:AdjustSpeed(math.clamp(speed / 12.8 / model:GetScale(), 0.5, 1.6))
		elseif walk.IsPlaying then
			walk:Stop(0.2)
		end
	end)
end

function Companion:setMode(mode: string)
	self.mode = mode
	self.chaseTarget = nil
	if mode == "Follow" then
		self.humanoid.WalkSpeed = Config.FollowSpeed
	elseif mode == "Hunt" then
		self.humanoid.WalkSpeed = self.huntSpeed
	elseif mode == "Patrol" then
		self.humanoid.WalkSpeed = Config.PatrolSpeed
	else
		self:_stop()
	end
end

-- Megnyugtatás: ennyi másodpercig áll, utána magától folytatja (nextMode vagy az előző állapot).
function Companion:calm(seconds: number, nextMode: string?)
	if self.chaseTarget and self.mode == "Patrol" then
		self:setFace("sleep")
	end
	if nextMode then
		self.calmNext = nextMode
	elseif self.mode == "Hunt" or self.mode == "Patrol" then
		self.calmNext = self.mode
	end
	self.calmUntil = os.clock() + seconds
	self:setMode("Calm")
end

function Companion:teleport(target: CFrame)
	self.model:PivotTo(target)
	self:_stop()
end

-- Éppen ezt a játékost üldözi?
function Companion:isChasing(player: Player): boolean
	return self.chaseTarget == player
end

-- Arckifejezés: "kind" (kedves), "hunt" (izzó piros szem, széles vigyor), "sleep" (csukott szem).
function Companion:setFace(expression: string)
	Outfit.setFace(self.model, expression)
end

-- Lassan semmivé foszlik.
function Companion:fade(seconds: number)
	self:setMode("Idle")
	for step = 1, 10 do
		for _, part in self.model:GetDescendants() do
			if part:IsA("BasePart") and part ~= self.root then
				part.Transparency = math.max(part.Transparency, step / 10)
			end
		end
		task.wait(seconds / 10)
	end
	for _, effect in self.model:GetDescendants() do
		if effect:IsA("ParticleEmitter") or effect:IsA("PointLight") then
			effect.Enabled = false
		end
	end
	self.humanoid.DisplayName = "" -- a fölötte lebegő név is tűnjön el
end

function Companion:destroy()
	self.alive = false
	self.model:Destroy()
end

function Companion:_stop()
	self.route = nil
	self.humanoid:MoveTo(self.root.Position)
end

-- A játékos helye, ha most célpont lehet: él, nincs elbújva, és nem most kapták el.
function Companion:_targetPosition(player: Player): Vector3?
	local character = player.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	local playerHumanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not playerRoot or not playerHumanoid or playerHumanoid.Health <= 0 then
		return nil
	end
	if self.mode ~= "Follow" then
		local safeUntil = player:GetAttribute("SafeUntil") or 0
		local hiddenIn = player:GetAttribute("HiddenIn") or ""
		if safeUntil > os.clock() or hiddenIn ~= "" then
			return nil
		end
		if self.isSafe and self.isSafe(playerRoot.Position) then
			return nil
		end
	end
	return playerRoot.Position
end

-- A legközelebbi lehetséges célpont. Ha onlyVisible, akkor csak az számít, akit lát is.
function Companion:_nearestPlayer(onlyVisible: boolean?): (Player?, Vector3?, number)
	local bestPlayer, bestPosition, bestDistance = nil, nil, math.huge
	for _, player in Players:GetPlayers() do
		local position = self:_targetPosition(player)
		if position then
			local distance = (position - self.root.Position).Magnitude
			if distance < bestDistance and (not onlyVisible or self:_canSee(position)) then
				bestPlayer, bestPosition, bestDistance = player, position, distance
			end
		end
	end
	return bestPlayer, bestPosition, bestDistance
end

-- Látja-e ezt a pontot: elég közel van, előtte van (vagy egészen mellette), és nincs köztük fal.
function Companion:_canSee(position: Vector3): boolean
	local origin = self.root.Position + Vector3.new(0, 1.5, 0)
	local offset = position + Vector3.new(0, 1, 0) - origin
	local distance = offset.Magnitude
	if distance > Config.SightDistance then
		return false
	end
	if distance > 6 and self.root.CFrame.LookVector:Dot(offset.Unit) < 0.25 then
		return false
	end

	-- A karakterek nem takarnak, csak a falak és a bútorok.
	local ignore = { self.model }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(origin, offset, params) == nil
end

-- Ha most veszítette el a célpontot, a hozzá legközelebbi (nem megvilágított) ponton kezdi
-- a keresést, nem ott, ahol a járőrözést rég abbahagyta.
function Companion:_searchNear(position: Vector3)
	local best = math.huge
	for index, point in PATROL_POINTS do
		local distance = (point - position).Magnitude
		if distance < best and not (self.isSafe and self.isSafe(point)) then
			best = distance
			self.patrolIndex = index
		end
	end
end

-- Elindul a következő járőrpont felé; ha odaért, körülnéz, és jön az utána következő.
function Companion:_patrol()
	if self.lastKnown then
		self:_searchNear(self.lastKnown)
		self.lastKnown = nil
	end
	if os.clock() < self.lookUntil then
		self:_stop()
		return
	end
	self.humanoid.WalkSpeed = Config.PatrolSpeed
	local goal = PATROL_POINTS[self.patrolIndex]
	local offset = goal - self.root.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude < 4 then
		self.lookUntil = os.clock() + LOOK_AROUND_TIME
		-- A biztonságos (gyertyával megvilágított) pontokat kihagyja.
		for _ = 1, #PATROL_POINTS do
			self.patrolIndex = self.patrolIndex % #PATROL_POINTS + 1
			goal = PATROL_POINTS[self.patrolIndex]
			if not (self.isSafe and self.isSafe(goal)) then
				break
			end
		end
		self:_stop()
		return
	end
	self:_moveToward(goal)
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Útvonalkeresés a falak körül. A kiszámolt utat végigköveti, és csak akkor tervez újat,
-- ha a cél elmozdult, az út elfogyott, vagy régóta ugyanazon halad: így nem kapkod ide-oda.
function Companion:_moveToward(goal: Vector3)
	local now = os.clock()
	local moved = self.routeGoal == nil or flatDistance(self.routeGoal, goal) > REPLAN_DISTANCE
	if moved or self.route == nil or now - self.routeTime > REPLAN_INTERVAL then
		local path: Path = self.path
		local ok = pcall(function()
			path:ComputeAsync(self.root.Position, goal)
		end)
		self.routeGoal = goal
		self.routeTime = now
		if ok and path.Status == Enum.PathStatus.Success then
			self.route = path:GetWaypoints()
			self.routeIndex = 2 -- az első pont a saját helye
		elseif moved then
			self.route = nil -- a régi út már rossz helyre vinne
		end
	end

	local route = self.route
	if route then
		-- A már elért pontokat átlépi; az utolsónál megy tovább a célig.
		while self.routeIndex <= #route and flatDistance(route[self.routeIndex].Position, self.root.Position) < WAYPOINT_REACHED do
			self.routeIndex += 1
		end
		if self.routeIndex <= #route then
			self.humanoid:MoveTo(route[self.routeIndex].Position)
			return
		end
		self.route = nil
	end

	-- Nincs útvonal (vagy már majdnem ott van): egyenesen a cél felé.
	self.humanoid:MoveTo(goal)
end

-- Üldözi a célpontot, és elkapja, ha odaér.
function Companion:_chase(player: Player, position: Vector3)
	self.humanoid.WalkSpeed = self.huntSpeed
	self.lastKnown = position
	self.lookUntil = 0
	if (position - self.root.Position).Magnitude <= Config.CatchDistance then
		if self.onCatch then
			self.onCatch(player)
		end
	else
		self:_moveToward(position)
	end
end

function Companion:_step()
	if self.mode == "Idle" then
		return
	elseif self.mode == "Calm" then
		if os.clock() >= self.calmUntil then
			self:setMode(self.calmNext)
		end
	elseif self.mode == "Follow" then
		local _, position, distance = self:_nearestPlayer()
		if position and distance > Config.FollowDistance then
			self:_moveToward(position)
		else
			self:_stop()
		end
	elseif self.mode == "Hunt" then
		local player, position = self:_nearestPlayer()
		-- Ha épp elbújtak előle (szekrény, gyertyafény), egy darabig keresgél, és nem
		-- vált azonnal vissza: különben a fénykör szélén ide-oda rángatózna.
		if self.chaseTarget and not player then
			self.searchUntil = os.clock() + SEARCH_TIME
		elseif os.clock() < self.searchUntil then
			player, position = nil, nil
		end
		self.chaseTarget = player
		if player and position then
			self:_chase(player, position)
		else
			self:_patrol() -- mindenki elbújt: keresgél
		end
	elseif self.mode == "Patrol" then
		self:_stepPatrol()
	end
end

function Companion:_stepPatrol()
	local now = os.clock()
	local seen = self:_nearestPlayer(true)
	if seen then
		if self.chaseTarget == nil then
			self:setFace("hunt")
			if self.onSpot then
				self.onSpot(seen)
			end
		end
		self.chaseTarget = seen
		self.lastSeen = now
	end

	local target = self.chaseTarget
	local position = target and target.Parent and self:_targetPosition(target)
	if target and position and now - self.lastSeen < Config.LoseSightTime then
		self:_chase(target, position)
	else
		if target then
			self.chaseTarget = nil
			self:setFace("sleep")
		end
		self:_patrol()
	end
end

return Companion
