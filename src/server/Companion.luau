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

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- A Roblox alap R15 animációi (minden játékban használhatók)
local IDLE_ANIMATION = "rbxassetid://507766388"
local WALK_ANIMATION = "rbxassetid://507777826"

local STEP_INTERVAL = 0.15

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

-- Egy kis doboz hozzáhegesztve a karakter egyik testrészéhez (haj, masni, szoknya).
local function attach(model: Model, base: BasePart, name: string, size: Vector3, offset: Vector3, color: Color3)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = base.CFrame * CFrame.new(offset)
	part.Parent = model

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = part
	weld.Parent = part
end

-- Arc: nagy szemek, pír és kis száj apró lapkákból. A nevük alapján tudja a setFace átszínezni.
local function buildFace(model: Model, head: BasePart)
	for _, child in head:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	local front = -(head.Size.Z / 2 + 0.01)
	for _, side in { -1, 1 } do
		attach(model, head, "FaceEye", Vector3.new(0.24, 0.34, 0.08), Vector3.new(side * 0.27, 0.02, front), Color3.fromRGB(110, 80, 150))
		attach(model, head, "FaceShine", Vector3.new(0.09, 0.1, 0.08), Vector3.new(side * 0.27 + 0.05, 0.1, front - 0.02), Color3.fromRGB(255, 255, 255))
		attach(model, head, "FaceLash", Vector3.new(0.3, 0.06, 0.08), Vector3.new(side * 0.27, 0.2, front - 0.01), Color3.fromRGB(45, 35, 50))
		attach(model, head, "FaceBlush", Vector3.new(0.18, 0.07, 0.06), Vector3.new(side * 0.36, -0.22, front + 0.01), Color3.fromRGB(255, 165, 175))
	end
	attach(model, head, "FaceMouth", Vector3.new(0.16, 0.05, 0.08), Vector3.new(0, -0.32, front), Color3.fromRGB(150, 60, 80))
end

-- Beépített kinézet: ezüst haj két copffal, masni és szoknya, katalógus nélkül.
-- A karakter -Z irányba néz, tehát a +Z a háta.
local function decorate(model: Model)
	local settings = Config.Companion
	local hair = settings.HairColor
	local accent = settings.AccentColor

	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local s = head.Size
		attach(model, head, "HairTop", Vector3.new(s.X + 0.3, 0.4, s.Z + 0.3), Vector3.new(0, s.Y / 2 + 0.05, 0), hair)
		attach(model, head, "HairBack", Vector3.new(s.X + 0.3, s.Y + 1.4, 0.3), Vector3.new(0, -0.55, s.Z / 2 + 0.1), hair)
		-- A frufru csak a homlok tetejét takarja, hogy a szeme látsszon.
		attach(model, head, "HairBangs", Vector3.new(s.X + 0.3, 0.16, 0.2), Vector3.new(0, s.Y / 2 - 0.07, -(s.Z / 2 + 0.05)), hair)
		for _, side in { -1, 1 } do
			attach(model, head, "HairSide", Vector3.new(0.2, s.Y + 0.3, s.Z * 0.6), Vector3.new(side * (s.X / 2 + 0.05), -0.05, s.Z * 0.25), hair)
			attach(model, head, "HairTie", Vector3.new(0.5, 0.22, 0.5), Vector3.new(side * (s.X / 2 + 0.4), 0.15, 0.2), accent)
			attach(model, head, "Ponytail", Vector3.new(0.45, 2.3, 0.45), Vector3.new(side * (s.X / 2 + 0.4), -1.05, 0.2), hair)
			attach(model, head, "BowLoop", Vector3.new(0.55, 0.4, 0.2), Vector3.new(side * 0.35, s.Y / 2 + 0.45, 0), accent)
		end
		buildFace(model, head)
		attach(model, head, "BowKnot", Vector3.new(0.25, 0.3, 0.25), Vector3.new(0, s.Y / 2 + 0.42, 0), accent)
	end

	local hips = model:FindFirstChild("LowerTorso")
	if hips and hips:IsA("BasePart") then
		local s = hips.Size
		attach(model, hips, "Skirt", Vector3.new(s.X + 0.5, 0.9, s.Z + 0.5), Vector3.new(0, -0.3, 0), settings.DressColor)
		attach(model, hips, "SkirtHem", Vector3.new(s.X + 0.7, 0.2, s.Z + 0.7), Vector3.new(0, -0.8, 0), Color3.fromRGB(255, 255, 255))
	end

	local chest = model:FindFirstChild("UpperTorso")
	if chest and chest:IsA("BasePart") then
		local s = chest.Size
		for _, side in { -1, 1 } do
			attach(model, chest, "RibbonLoop", Vector3.new(0.4, 0.3, 0.12), Vector3.new(side * 0.28, s.Y / 2 - 0.3, -(s.Z / 2 + 0.04)), accent)
		end
		attach(model, chest, "RibbonKnot", Vector3.new(0.18, 0.22, 0.16), Vector3.new(0, s.Y / 2 - 0.3, -(s.Z / 2 + 0.05)), accent)
	end
end

-- Theo: nincs arca, csak két izzó szeme, magas gallérja és kalapja.
local function decorateTheo(model: Model, settings)
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	for _, child in head:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	local s = head.Size
	local black = settings.DressColor
	for _, side in { -1, 1 } do
		attach(model, head, "TheoEye", Vector3.new(0.2, 0.09, 0.08), Vector3.new(side * 0.26, 0.05, -(s.Z / 2 + 0.01)), settings.AccentColor)
		attach(model, head, "Collar", Vector3.new(0.2, 0.7, s.Z + 0.3), Vector3.new(side * (s.X / 2 + 0.15), -s.Y / 2, 0.1), black)
	end
	attach(model, head, "HatBrim", Vector3.new(s.X + 0.9, 0.12, s.Z + 0.9), Vector3.new(0, s.Y / 2, 0), black)
	attach(model, head, "HatTop", Vector3.new(s.X + 0.1, 0.9, s.Z + 0.1), Vector3.new(0, s.Y / 2 + 0.5, 0), black)
	for _, part in model:GetChildren() do
		if part.Name == "TheoEye" then
			part.Material = Enum.Material.Neon
		end
	end
end

local function buildRig(settings): Model

	local description = Instance.new("HumanoidDescription")
	description.HeadColor = settings.SkinColor
	description.LeftArmColor = settings.SkinColor
	description.RightArmColor = settings.SkinColor
	description.TorsoColor = settings.DressColor
	description.LeftLegColor = settings.LegColor
	description.RightLegColor = settings.LegColor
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

	if settings == Config.Theo then
		decorateTheo(model, settings)
	elseif settings.BuiltInLook then
		decorate(model)
	end
	if settings.Scale then
		model:ScaleTo(settings.Scale)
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
			if not walk.IsPlaying then
				walk:Play(0.2)
			end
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

-- Arckifejezés: "kind" (kedves), "hunt" (izzó piros szem), "sleep" (csukott szem).
function Companion:setFace(expression: string)
	for _, part in self.model:GetChildren() do
		if part:IsA("BasePart") then
			if part.Name == "FaceEye" then
				part.Transparency = if expression == "sleep" then 1 else 0
				part.Color = if expression == "hunt" then Color3.fromRGB(255, 30, 60) else Color3.fromRGB(110, 80, 150)
				part.Material = if expression == "hunt" then Enum.Material.Neon else Enum.Material.SmoothPlastic
			elseif part.Name == "FaceShine" then
				part.Transparency = if expression == "kind" then 0 else 1
			elseif part.Name == "FaceBlush" then
				part.Transparency = if expression == "hunt" then 1 else 0
			end
		end
	end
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
	self.humanoid.DisplayName = "" -- a fölötte lebegő név is tűnjön el
end

function Companion:destroy()
	self.alive = false
	self.model:Destroy()
end

function Companion:_stop()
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

-- Elindul a következő járőrpont felé; ha odaért, jön az utána következő.
function Companion:_patrol()
	self.humanoid.WalkSpeed = Config.PatrolSpeed
	local goal = PATROL_POINTS[self.patrolIndex]
	local offset = goal - self.root.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude < 4 then
		-- A biztonságos (gyertyával megvilágított) pontokat kihagyja.
		for _ = 1, #PATROL_POINTS do
			self.patrolIndex = self.patrolIndex % #PATROL_POINTS + 1
			goal = PATROL_POINTS[self.patrolIndex]
			if not (self.isSafe and self.isSafe(goal)) then
				break
			end
		end
	end
	self:_moveToward(goal)
end

-- Útvonalkeresés a falak körül: mindig a következő útpont felé indul.
function Companion:_moveToward(goal: Vector3)
	local path: Path = self.path
	local origin = self.root.Position
	local ok = pcall(function()
		path:ComputeAsync(origin, goal)
	end)

	if ok and path.Status == Enum.PathStatus.Success then
		local waypoints = path:GetWaypoints()
		for i = 2, #waypoints do
			if (waypoints[i].Position - origin).Magnitude > 3 then
				self.humanoid:MoveTo(waypoints[i].Position)
				return
			end
		end
	end

	-- Nincs útvonal (vagy már majdnem ott van): egyenesen a cél felé.
	self.humanoid:MoveTo(goal)
end

-- Üldözi a célpontot, és elkapja, ha odaér.
function Companion:_chase(player: Player, position: Vector3)
	self.humanoid.WalkSpeed = self.huntSpeed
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
