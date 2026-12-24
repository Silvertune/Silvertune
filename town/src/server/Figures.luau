--!nonstrict
-- A város lakói. A Felügyelő (Warden) és a Mosolyos saját formákból épül, lába nem látszik
-- a hosszú kabát alatt, ezért siklik. A szomszédok rendes Roblox-karakterek.

local Players = game:GetService("Players")

local Figures = {}

local rgb = Color3.fromRGB
local PLASTIC = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon
local INK = rgb(24, 20, 32)
local WHITE = rgb(255, 255, 255)

local function attach(model: Model, base: BasePart, name: string, size: Vector3, frame: CFrame, color: Color3, mesh: string?, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or PLASTIC
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = base.CFrame * frame
	part.Parent = model
	if mesh then
		local shape = Instance.new("SpecialMesh")
		shape.MeshType = if mesh == "egg" then Enum.MeshType.Sphere else Enum.MeshType.Cylinder
		shape.Parent = part
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = part
	weld.Parent = part
	return part
end

local UP = CFrame.Angles(0, 0, math.rad(90))

-- kind: "warden" (lámpással, arc nélkül) vagy "smile" (óriási mosolygó maszk)
function Figures.tall(kind: string, frame: CFrame, parent: Instance)
	local model = Instance.new("Model")
	model.Name = if kind == "smile" then "Smiler" else "Warden"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 4, 2)
	root.Transparency = 1
	root.CanQuery = false
	root.Parent = model
	model.PrimaryPart = root

	local coat = if kind == "smile" then rgb(120, 34, 52) else rgb(38, 34, 52)
	local function egg(name, size, x, y, z, color, turn: CFrame?, material)
		return attach(model, root, name, size, CFrame.new(x, y, z) * (turn or CFrame.new(0, 0, 0)), color, "egg", material)
	end
	local function tube(name, width, height, y, color)
		return attach(model, root, name, Vector3.new(height, width, width * 0.85), CFrame.new(0, y, 0) * UP, color, "tube")
	end

	-- A gyökér közepe 4 magasan van a talaj fölött.
	for step = 0, 9 do
		tube("Coat", 3.7 - step * 0.16 + (step / 9) ^ 4 * 0.3, 0.9, -3.5 + step * 0.78, coat:Lerp(INK, 0.4 - step * 0.045))
	end
	egg("Shoulders", Vector3.new(3.4, 1.8, 2), 0, 3.7, 0, coat)
	for button = 0, 3 do
		egg("Button", Vector3.new(0.3, 0.3, 0.2), 0, 3 - button * 1.1, -1.03 - button * 0.09, rgb(214, 176, 92))
	end
	for _, side in { -1, 1 } do
		egg("Arm", Vector3.new(0.85, 5.6, 0.9), side * 1.85, 1.2, -0.2, coat:Lerp(INK, 0.2), CFrame.Angles(math.rad(8), 0, math.rad(side * 7)))
		egg("Hand", Vector3.new(0.6, 1, 0.5), side * 2.2, -1.8, -0.6, rgb(226, 220, 214))
		for finger = -1, 1 do
			egg("Finger", Vector3.new(0.16, 1.3, 0.16), side * 2.2 + finger * 0.18, -2.7, -0.7, rgb(226, 220, 214))
		end
	end
	egg("Neck", Vector3.new(0.7, 1.4, 0.7), 0, 4.7, 0, rgb(226, 220, 214))

	local head = attach(model, root, "Head", Vector3.new(1.9, 2.3, 1.8), CFrame.new(0, 6, 0), rgb(232, 226, 220), "egg")
	if kind == "smile" then
		attach(model, root, "Mask", Vector3.new(0.3, 3.6, 3.6), CFrame.new(0, 6.1, -0.95) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 214, 84), "tube")
		for _, side in { -1, 1 } do
			egg("Eye", Vector3.new(0.42, 0.9, 0.2), side * 0.6, 6.6, -1.14, INK)
		end
		for piece = -4, 4 do
			local x = piece * 0.27
			egg("Smile", Vector3.new(0.36, 0.2, 0.16), x, 5.28 + piece * piece * 0.045, -1.14, INK, CFrame.Angles(0, 0, math.rad(piece * 11)))
		end
	else
		-- Arc helyett csak két mélyedés
		for _, side in { -1, 1 } do
			egg("Socket", Vector3.new(0.5, 0.6, 0.2), side * 0.42, 6.15, -0.82, rgb(150, 142, 150))
		end
		local lantern = attach(model, root, "Lantern", Vector3.new(1.1, 1.5, 1.1), CFrame.new(2.2, -3.2, -1.1), rgb(255, 214, 130), nil, NEON)
		attach(model, root, "LanternTop", Vector3.new(1.4, 0.3, 1.4), CFrame.new(2.2, -2.35, -1.1), INK)
		local glow = Instance.new("PointLight")
		glow.Color = rgb(255, 206, 130)
		glow.Range = 20
		glow.Brightness = 1.6
		glow.Parent = lantern
	end
	-- A Mosolyoson följebb ül a kalap, hogy a karimája ne takarja a maszkot.
	local hat = if kind == "smile" then 0.95 else 0
	attach(model, root, "HatBrim", Vector3.new(0.25, 3.2, 3.2), CFrame.new(0, 7 + hat, 0) * UP, INK, "tube")
	attach(model, root, "Hat", Vector3.new(2, 1.9, 1.9), CFrame.new(0, 8 + hat, 0) * UP, INK, "tube")
	attach(model, root, "HatBand", Vector3.new(0.35, 1.98, 1.98), CFrame.new(0, 7.35 + hat, 0) * UP, coat, "tube")

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.AutomaticScalingEnabled = false
	humanoid.HipHeight = 2
	humanoid.DisplayName = ""
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model:PivotTo(CFrame.new(frame.Position.X, 4.1, frame.Position.Z) * (frame - frame.Position))
	model.Parent = parent
	return { model = model, root = root, humanoid = humanoid, head = head }
end

local SKINS = { rgb(244, 208, 178), rgb(196, 146, 108), rgb(126, 86, 64), rgb(232, 184, 150) }
local HAIRS = { rgb(70, 46, 38), rgb(222, 180, 96), rgb(40, 34, 44), rgb(168, 78, 52), rgb(190, 186, 196) }
local SHIRTS = { rgb(208, 92, 88), rgb(84, 134, 186), rgb(232, 180, 84), rgb(110, 160, 108), rgb(156, 112, 180), rgb(232, 142, 164) }
local NAMES = { "Mr. Pell", "Mrs. Orrin", "Tilda", "Old Bram", "Miss Finch", "Dot", "Mr. Hask", "Wren", "Agnes", "Little Joss", "Mrs. Vale", "Corwin" }

-- A nem emberi szomszéd ismertetőjegyei; mindig csak az egyik látszik rajta.
Figures.Tells = { "faceless", "eyes", "tall", "name" }

-- A karakterek betöltése a Roblox szerveréről jön, és lassú lehet. Ezért induláskor, a háttérben
-- mind elkészül egyszer, a kör elején pedig már csak lemásoljuk.
local templates = {}

local function buildRig(index: number)
	local skin = SKINS[(index - 1) % #SKINS + 1]
	local shirt = SHIRTS[(index - 1) % #SHIRTS + 1]
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = skin
	description.LeftArmColor = shirt
	description.RightArmColor = shirt
	description.TorsoColor = shirt
	description.LeftLegColor = rgb(70, 66, 92)
	description.RightLegColor = rgb(70, 66, 92)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	end)
	if ok and model and model:FindFirstChildOfClass("Humanoid") and model:FindFirstChild("HumanoidRootPart") and model:FindFirstChild("Head") then
		return model
	end
	warn("[Figures] A szomszéd karaktere nem tölthető be:", model)
	return nil
end

local function neighbourRig(index: number)
	local template = templates[index] or buildRig(index)
	templates[index] = template
	return template and template:Clone()
end

function Figures.prepare()
	task.spawn(function()
		for index = 1, #NAMES do
			templates[index] = templates[index] or buildRig(index)
		end
	end)
end

-- tell: nil (rendes ember) vagy a Tells egyike
function Figures.neighbour(index: number, tell: string?, frame: CFrame, parent: Instance)
	local skin = SKINS[(index - 1) % #SKINS + 1]
	local hair = HAIRS[(index * 3 - 1) % #HAIRS + 1]
	local model = neighbourRig(index)
	if not model then
		return nil
	end
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local name = NAMES[(index - 1) % #NAMES + 1]
	model.Name = "Neighbour" .. index
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	humanoid.DisplayName = if tell == "name" then "Human" else name
	humanoid.NameDisplayDistance = 45

	for _, child in head:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	local size = head.Size
	local function onHead(partName, partSize, x, y, z, color, turn: CFrame?, material)
		return attach(model, head, partName, partSize, CFrame.new(x * size.X, y * size.Y, z * size.Z) * (turn or CFrame.new(0, 0, 0)), color, "egg", material)
	end
	onHead("Hair", Vector3.new(size.X * 1.3, size.Y * 0.95, size.Z * 1.3), 0, 0.36, 0.1, hair)
	onHead("Hair", Vector3.new(size.X * 1.1, size.Y * (if index % 2 == 0 then 1.5 else 0.9), size.Z * 0.6), 0, if index % 2 == 0 then -0.2 else 0.05, 0.36, hair)
	if tell ~= "faceless" then
		local eye = if tell == "eyes" then rgb(255, 40, 50) else INK
		for _, side in { -1, 1 } do
			onHead("Eye", Vector3.new(0.17, 0.27, 0.12), side * 0.2, 0.04, -0.5, eye, nil, if tell == "eyes" then NEON else nil)
			onHead("Cheek", Vector3.new(0.2, 0.12, 0.08), side * 0.3, -0.16, -0.47, skin:Lerp(rgb(240, 110, 110), 0.4))
		end
		for piece = -1, 1 do
			onHead("Mouth", Vector3.new(0.17, 0.07, 0.1), piece * 0.1, -0.24 + math.abs(piece) * 0.035, -0.49, rgb(120, 50, 56), CFrame.Angles(0, 0, math.rad(piece * 22)))
		end
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Not human!"
	prompt.ObjectText = if tell == "name" then "Human" else name
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = root

	if tell == "tall" then
		model:ScaleTo(1.4)
	end
	model:PivotTo(CFrame.new(frame.Position.X, 3.5, frame.Position.Z))
	model.Parent = parent
	return { model = model, root = root, humanoid = humanoid, head = head, prompt = prompt, name = name }
end

-- Álló alak a játékos háta mögött, amikor elviszik.
function Figures.behind(root: BasePart, parent: Instance)
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local spot = root.Position - flat * 4
	local figure = Figures.tall("warden", CFrame.lookAt(spot, spot + flat), parent)
	figure.root.Anchored = true
	figure.model:PivotTo(CFrame.lookAt(spot, spot + flat) + Vector3.new(0, 1, 0))
	return figure
end

return Figures
