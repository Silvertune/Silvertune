--!nonstrict
-- Mozgatja a szereplőket: útvonalat keres, végigköveti, és lejátssza a járás-animációt.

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
	self.humanoid:MoveTo(self.root.Position)
end

-- Ismételten kell hívni; igazat ad, ha odaért.
function Walker:goTo(goal: Vector3, speed: number): boolean
	self.humanoid.WalkSpeed = speed
	if self:distance(goal) < 3 then
		self:stop()
		return true
	end
	local now = os.clock()
	local moved = self.goal == nil or flatDistance(self.goal, goal) > 4
	if moved or self.route == nil or now - self.plannedAt > 2 then
		self.goal = goal
		self.plannedAt = now
		local ok = pcall(function()
			self.path:ComputeAsync(self.root.Position, goal)
		end)
		if ok and self.path.Status == Enum.PathStatus.Success then
			self.route = self.path:GetWaypoints()
			self.index = 2
		elseif moved then
			self.route = nil
		end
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
	end
	self.humanoid:MoveTo(goal)
	return false
end

function Walker:destroy()
	self.figure.model:Destroy()
end

return Walker
