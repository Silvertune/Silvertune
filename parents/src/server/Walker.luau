--!nonstrict
-- (A Wrongwickből átvéve.) Mozgatja a szereplőket: útvonalat keres, végigköveti, és lejátssza a járás-animációt.

local PathfindingService = game:GetService("PathfindingService")

local IDLE_ANIMATION = "rbxassetid://507766388"
local WALK_ANIMATION = "rbxassetid://507777826"

local Walker = {}
Walker.__index = Walker

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Walker.new(figure, animated: boolean)
	local self = setmetatable({}, Walker)
	self.figure = figure
	self.root = figure.root
	self.humanoid = figure.humanoid
	self.route = nil
	self.index = 2
	self.goal = nil
	self.plannedAt = 0
	self.planning = false
	self.direct = false
	self.checkedAt = 0
	self.checkedFrom = figure.root.Position
	self.sideUntil = 0
	self.path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = false })
	pcall(function()
		self.root:SetNetworkOwner(nil) -- a szerver mozgassa, ne egy közeli játékos gépe
	end)
	if animated then
		self:_animate()
	end
	return self
end

function Walker:_animate()
	local humanoid = self.humanoid
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local function load(id: string, priority: Enum.AnimationPriority)
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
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
			walk:AdjustSpeed(math.clamp(speed / 12.8, 0.5, 1.6))
		elseif walk.IsPlaying then
			walk:Stop(0.2)
		end
	end)
end

function Walker:distance(position: Vector3): number
	return flatDistance(self.root.Position, position)
end

function Walker:stop()
	self.route = nil
	self.goal = nil
	self.direct = false
	self.humanoid:MoveTo(self.root.Position)
end

-- Új utat keres a háttérben. Amíg számol, a szereplő a régi útján megy tovább.
function Walker:_plan(goal: Vector3)
	if self.planning then
		return
	end
	self.planning = true
	self.goal = goal
	self.plannedAt = os.clock()
	task.spawn(function()
		local path = self.path
		local ok = pcall(function()
			path:ComputeAsync(self.root.Position, goal)
		end)
		self.planning = false
		if self.goal ~= goal then
			return -- közben megállították
		end
		if ok and path.Status == Enum.PathStatus.Success then
			self.route = path:GetWaypoints()
			self.index = 2
			self.direct = false
		else
			self.route = nil
			self.direct = true -- nincs út: egyenesen próbálja
		end
	end)
end

-- Ha másfél másodperce alig mozdult, oldalra lép egyet, és újratervez.
function Walker:_unstick(now: number): boolean
	if now < self.sideUntil then
		return true
	end
	if now - self.checkedAt > 1.5 then
		local moved = flatDistance(self.root.Position, self.checkedFrom)
		local fresh = now - self.checkedAt < 3 -- közben végig menni akart
		self.checkedAt = now
		self.checkedFrom = self.root.Position
		if fresh and moved < 1 and (self.route or self.direct) then
			local angle = math.random() * math.pi * 2
			self.humanoid:MoveTo(self.root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 5)
			self.sideUntil = now + 0.7
			self.route = nil
			self.plannedAt = 0
			return true
		end
	end
	return false
end

-- Ismételten kell hívni; igazat ad, ha odaért.
function Walker:goTo(goal: Vector3, speed: number): boolean
	self.humanoid.WalkSpeed = speed
	if self:distance(goal) < 3 then
		self:stop()
		return true
	end
	local now = os.clock()
	if self:_unstick(now) then
		return false
	end
	local moved = self.goal == nil or flatDistance(self.goal, goal) > 4
	if moved or (self.route == nil and not self.direct) or now - self.plannedAt > 2 then
		self:_plan(goal)
	end
	local route = self.route
	if route then
		while self.index <= #route and self:distance(route[self.index].Position) < 2.5 do
			self.index += 1
		end
		if self.index <= #route then
			self.humanoid:MoveTo(route[self.index].Position)
			return false
		end
		self.route = nil
		self.humanoid:MoveTo(goal)
	elseif self.direct then
		self.humanoid:MoveTo(goal)
	end
	return false
end

function Walker:destroy()
	self.goal = nil
	self.figure.model:Destroy()
end

return Walker
