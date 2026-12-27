--!nonstrict
-- A család: rendes Roblox-karakterek hajjal, ruhával és kétféle (vidám, duzzogó) arccal.
-- Az alaptest a Roblox szerveréről jön; ha nem tölthető be, saját, lebegő figura készül helyette.
--
-- Mozdulatok: a szerver lehorgonyozza a figurát, és kiírja az "Act" és a "Home" attribútumot,
-- az ugrálást és a pörgést pedig minden játékos gépe maga rajzolja (Actors.client).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local Figures = {}
local Figure = {}
Figure.__index = Figure

local rgb = Color3.fromRGB
local INK = rgb(44, 36, 54)
local WHITE = rgb(255, 255, 255)
local UP = CFrame.Angles(0, 0, math.rad(90))
local SKINS = { rgb(255, 216, 184), rgb(214, 160, 118), rgb(142, 96, 70), rgb(244, 196, 160), rgb(180, 126, 92), rgb(255, 224, 196) }
local HAIRS = { rgb(150, 84, 48), rgb(64, 44, 40), rgb(38, 32, 40), rgb(226, 178, 90), rgb(84, 54, 40), rgb(190, 88, 50) }
local LOOKS = {
	mom = { shirt = rgb(255, 116, 150), pants = rgb(92, 98, 170), shoes = rgb(236, 74, 110), scale = 1.2 },
	dad = { shirt = rgb(92, 156, 236), pants = rgb(96, 82, 74), shoes = rgb(74, 52, 46), scale = 1.3 },
	grandpa = { shirt = rgb(112, 176, 116), pants = rgb(150, 126, 100), shoes = rgb(198, 92, 84), scale = 1.12 },
	grandma = { shirt = rgb(186, 140, 226), pants = rgb(120, 92, 168), shoes = rgb(255, 150, 176), scale = 1.08 },
	bob = { shirt = rgb(255, 180, 48), pants = rgb(80, 176, 170), shoes = rgb(255, 250, 240), scale = 1.42 },
}
-- A Roblox alapkarakterének saját mozdulatai
local TRACKS = { dance = "rbxassetid://507771019", sit = "rbxassetid://2506281703", cheer = "rbxassetid://507770677", laugh = "rbxassetid://507770818" }

pcall(function()
	PhysicsService:RegisterCollisionGroup("Family")
	PhysicsService:RegisterCollisionGroup("Kids")
	-- A szülők egymáson és a gyerekeken is átmennek, hogy senki ne ragadjon be egy ajtóba.
	PhysicsService:CollisionGroupSetCollidable("Family", "Family", false)
	PhysicsService:CollisionGroupSetCollidable("Family", "Kids", false)
end)

function Figures.setGroup(model: Instance, group: string)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
end

local function attach(model, base, name: string, size: Vector3, frame: CFrame, color: Color3, mesh: string?, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CastShadow = math.max(size.X, size.Y, size.Z) > 1.1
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

local template = nil
local loading = false

local function loadTemplate()
	while loading do
		task.wait(0.1)
	end
	if template then
		return template
	end
	loading = true
	for try = 1, 3 do
		local ok, model = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		end)
		if ok and model and model:FindFirstChildOfClass("Humanoid") and model:FindFirstChild("HumanoidRootPart") and model:FindFirstChild("Head") then
			template = model
			break
		end
		warn("[Figures] A karakter nem tölthető be:", model)
		task.wait(try)
	end
	loading = false
	return template
end

-- Tartalék test: gömbölyű figura láb nélkül
local function simpleRig()
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.Parent = model
	model.PrimaryPart = root
	attach(model, root, "UpperTorso", Vector3.new(2.4, 4, 1.8), CFrame.new(0, -0.9, 0), WHITE, "egg")
	attach(model, root, "Head", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 1.6, 0), WHITE, "egg")
	attach(model, root, "RightHand", Vector3.new(0.6, 0.6, 0.6), CFrame.new(1.4, -0.6, -0.4), WHITE, "egg")
	attach(model, root, "LeftHand", Vector3.new(0.6, 0.6, 0.6), CFrame.new(-1.4, -0.6, -0.4), WHITE, "egg")
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.RequiresNeck = false
	humanoid.HipHeight = 2
	humanoid.Parent = model
	return model
end

local BELLY = { mom = 1, dad = 1.12, grandpa = 1.2, grandma = 1.22, bob = 1.38 }

-- A gömbölyű has eleje a törzs közepéhez képest (x, y): erre kerülnek a ruha díszei
local function frontOf(kind: string, box: Vector3, x: number, y: number): number
	local wide, tall, deep = box.X * 0.53, 1.3, box.Z * 0.72 * BELLY[kind]
	return -deep * math.sqrt(math.max(0.05, 1 - (x / wide) * (x / wide) - ((y + 0.25) / tall) * ((y + 0.25) / tall)))
end

local function round(self, kind: string, look, skin: Color3)
	local model = self.model
	local skirt = kind == "mom" or kind == "grandma"
	local bare = kind == "mom" or kind == "bob" -- rövid ujjú
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.Transparency = 1
		end
	end
	local function shell(partName: string, name: string, size: Vector3, frame: CFrame, color: Color3)
		local part = model:FindFirstChild(partName)
		if part then
			attach(model, part, name, size, frame, color, "egg")
		end
	end
	local head = self.head.Size
	shell("Head", "Face", Vector3.new(1.16 * head.X, 1.14 * head.Y, 1.04 * head.Z), CFrame.new(0, 0, 0), skin)
	local torso = model:FindFirstChild("UpperTorso").Size
	local belly = BELLY[kind]
	shell("UpperTorso", "Body", Vector3.new(torso.X * 1.06, 2.6, torso.Z * 1.44 * belly), CFrame.new(0, -0.25, 0), look.shirt)
	if skirt then
		shell("LowerTorso", "Skirt", Vector3.new(torso.X * 1.2, 2.2, torso.Z * 1.8), CFrame.new(0, -0.55, 0), look.pants)
	else
		shell("LowerTorso", "Hips", Vector3.new(torso.X * 1.02, 1.5, torso.Z * 1.36 * belly), CFrame.new(0, -0.2, 0), look.pants)
	end
	for _, side in { "Left", "Right" } do
		local inward = if side == "Left" then 0.16 else -0.16
		shell(side .. "UpperArm", "Sleeve", Vector3.new(0.92, 1.6, 0.96), CFrame.new(inward, 0, 0), look.shirt)
		shell(side .. "LowerArm", "Forearm", Vector3.new(0.74, 1.5, 0.78), CFrame.new(inward, 0, 0), if bare then skin else look.shirt)
		shell(side .. "Hand", "Palm", Vector3.new(0.8, 0.8, 0.8), CFrame.new(inward, -0.1, 0), skin)
		shell(side .. "UpperLeg", "Thigh", Vector3.new(0.98, 1.7, 1.04), CFrame.new(0, 0, 0), look.pants)
		shell(side .. "LowerLeg", "Shin", Vector3.new(0.8, 1.6, 0.86), CFrame.new(0, 0, 0), if skirt then skin else look.pants)
		shell(side .. "Foot", "Shoe", Vector3.new(0.98, 0.72, 1.5), CFrame.new(0, 0.1, -0.2), look.shoes)
	end
end

local function dress(self, kind: string, look, skin: Color3, hair: Color3)
	local model = self.model
	local head = self.head
	local size = head.Size
	local function onHead(name, partSize, x, y, z, color, turn, mesh, material)
		return attach(model, head, name, partSize * size, CFrame.new(x * size.X, y * size.Y, z * size.Z) * (turn or CFrame.new(0, 0, 0)), color, mesh or "egg", material)
	end
	local old = kind == "grandpa"
	if old then
		hair = rgb(240, 240, 244)
	elseif kind == "grandma" then
		hair = rgb(214, 206, 230)
	end

	-- Kerek fej és puha, gömbölyű test a szögletes helyett; a rejtett testrészekkel együtt mozog
	if model:FindFirstChild("LeftUpperArm") then
		round(self, kind, look, skin)
	end

	-- Haj
	if kind == "bob" then
		onHead("Cap", Vector3.new(1.16, 0.7, 1.16), 0, 0.42, 0.02, rgb(236, 72, 72))
		onHead("CapBrim", Vector3.new(0.8, 0.1, 0.7), 0, 0.36, 0.62, rgb(236, 72, 72))
	elseif not old then
		onHead("Hair", Vector3.new(1.16, 0.66, 1.16), 0, 0.44, 0.04, hair)
		for lock = -2, 2 do
			onHead("Hair", Vector3.new(0.32, 0.34, 0.24), lock * 0.19, 0.38, -0.45 + math.abs(lock) * 0.07, hair)
		end
	end
	local long = kind == "mom"
	onHead("Hair", Vector3.new(1.14, if long then 1.7 else 0.8, 0.55), 0, if long then -0.2 else 0.1, 0.36, hair)
	for _, side in { -1, 1 } do
		onHead("Hair", Vector3.new(0.24, if long then 1.5 else 0.5, 0.6), side * 0.52, if long then -0.18 else 0.16, 0.14, hair)
	end
	if long or kind == "grandma" then
		onHead("Bun", Vector3.new(0.6, 0.55, 0.6), 0, 0.95, 0.1, hair)
	end

	-- Arc: a szemek közösek, a száj és a szemöldök kétféle
	for _, side in { -1, 1 } do
		if kind == "bob" then
			onHead("Glasses", Vector3.new(0.4, 0.28, 0.12), side * 0.21, 0.07, -0.51, INK)
		else
			onHead("EyeWhite", Vector3.new(0.26, 0.34, 0.1), side * 0.2, 0.06, -0.47, WHITE)
			onHead("Eye", Vector3.new(0.15, 0.22, 0.1), side * 0.19, 0.05, -0.51, INK)
		end
		onHead("Cheek", Vector3.new(0.2, 0.13, 0.08), side * 0.32, -0.15, -0.45, skin:Lerp(rgb(255, 90, 100), 0.45))
		table.insert(self.sad, onHead("Brow", Vector3.new(0.32, 0.08, 0.1), side * 0.2, 0.3, -0.52, INK, CFrame.Angles(0, 0, math.rad(side * 24))))
		table.insert(self.sad, onHead("Tear", Vector3.new(0.11, 0.26, 0.1), side * 0.3, -0.16, -0.52, rgb(110, 200, 255), nil, nil, Enum.Material.Neon))
		if old then
			onHead("Moustache", Vector3.new(0.34, 0.17, 0.14), side * 0.14, -0.15, -0.52, hair, CFrame.Angles(0, 0, math.rad(side * -14)))
		elseif kind == "dad" then
			onHead("Moustache", Vector3.new(0.26, 0.12, 0.12), side * 0.11, -0.14, -0.53, hair, CFrame.Angles(0, 0, math.rad(side * -12)))
		end
	end
	if kind == "bob" then
		onHead("Glasses", Vector3.new(0.9, 0.07, 0.1), 0, 0.13, -0.51, INK)
	end
	onHead("Nose", Vector3.new(0.16, 0.14, 0.16), 0, -0.05, -0.54, skin:Lerp(rgb(230, 100, 80), 0.3))
	onHead("Tongue", Vector3.new(0.13, 0.07, 0.06), 0, -0.335, -0.455, rgb(255, 120, 130))
	for piece = -4, 4 do
		local bend = piece * piece * 0.006
		table.insert(self.happy, onHead("Smile", Vector3.new(0.09, 0.055, 0.07), piece * 0.045, -0.31 + bend, -0.47, rgb(120, 34, 50), CFrame.Angles(0, 0, math.rad(piece * 9))))
		table.insert(self.sad, onHead("Frown", Vector3.new(0.09, 0.055, 0.07), piece * 0.045, -0.24 - bend, -0.48, rgb(120, 34, 50), CFrame.Angles(0, 0, math.rad(piece * -9))))
	end

	-- Ruha
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local name = part.Name
			if name == "UpperTorso" or string.find(name, "Arm", 1, true) then
				part.Color = look.shirt
			elseif name == "LowerTorso" or string.find(name, "Leg", 1, true) then
				part.Color = look.pants
			elseif string.find(name, "Foot", 1, true) then
				part.Color = INK
			end
		end
	end
	head.Color = skin
	for _, side in { "Left", "Right" } do
		local hand = model:FindFirstChild(side .. "Hand")
		if hand then
			hand.Color = skin
		end
		local lower = model:FindFirstChild(side .. "LowerArm")
		if lower and (kind == "mom" or kind == "bob") then
			lower.Color = skin
		end
	end
	local torso = model:FindFirstChild("UpperTorso")
	local box = torso.Size
	-- Minden dísz a has görbületét követi.
	local function pin(name: string, size: Vector3, x: number, y: number, color: Color3, mesh: string?, tilt: number?)
		local slope = math.deg(math.atan((frontOf(kind, box, x, y + 0.2) - frontOf(kind, box, x, y - 0.2)) / 0.4))
		attach(model, torso, name, size, CFrame.new(x, y, frontOf(kind, box, x, y) - 0.02) * CFrame.Angles(math.rad(slope), 0, math.rad(tilt or 0)), color, mesh)
	end
	if kind == "mom" then
		attach(model, torso, "Apron", Vector3.new(box.X * 0.8, 2.5, box.Z * 1.3), CFrame.new(0, -0.95, -0.42), rgb(255, 224, 140), "egg")
		attach(model, torso, "Pocket", Vector3.new(0.78, 0.5, 0.2), CFrame.new(0, -1.05, -1.02), rgb(255, 150, 176))
		for bead = -3, 3 do
			pin("Pearl", Vector3.new(0.17, 0.17, 0.17), bead * 0.17, 0.58 + bead * bead * 0.022, WHITE, "egg")
		end
		for _, side in { -1, 1 } do
			onHead("Earring", Vector3.new(0.12, 0.12, 0.12), side * 0.56, -0.2, -0.06, rgb(255, 206, 72))
		end
	elseif kind == "dad" then
		for _, side in { -1, 1 } do
			pin("Collar", Vector3.new(0.5, 0.2, 0.16), side * 0.26, 0.68, WHITE, nil, side * 28)
		end
		pin("Knot", Vector3.new(0.34, 0.28, 0.24), 0, 0.56, rgb(200, 50, 56), "egg")
		pin("Tie", Vector3.new(0.3, 0.6, 0.12), 0, 0.22, rgb(236, 72, 72))
		pin("Tie", Vector3.new(0.38, 0.66, 0.12), 0, -0.34, rgb(236, 72, 72))
		pin("TieTip", Vector3.new(0.27, 0.27, 0.12), 0, -0.68, rgb(236, 72, 72), nil, 45)
	elseif old then
		for _, side in { -1, 1 } do
			for piece = 0, 4 do
				pin("Strap", Vector3.new(0.24, 0.46, 0.12), side * 0.5, 0.42 - piece * 0.36, rgb(140, 72, 60))
			end
			pin("Bow", Vector3.new(0.46, 0.4, 0.22), side * 0.2, 0.62, rgb(236, 72, 72), "egg", side * 18)
			onHead("Glass", Vector3.new(0.08, 0.46, 0.46), side * 0.2, 0.06, -0.44, rgb(214, 170, 70), CFrame.Angles(0, math.rad(90), 0), "tube")
		end
		pin("BowKnot", Vector3.new(0.22, 0.24, 0.24), 0, 0.62, rgb(190, 44, 52), "egg")
	elseif kind == "grandma" then
		for _, side in { -1, 1 } do
			onHead("Glass", Vector3.new(0.08, 0.46, 0.46), side * 0.2, 0.06, -0.44, rgb(214, 170, 70), CFrame.Angles(0, math.rad(90), 0), "tube")
			for fold = 0, 3 do -- kendő a vállán
				pin("Shawl", Vector3.new(0.62, 0.5, 0.3), side * (0.14 + fold * 0.24), 0.14 + fold * 0.17, if fold % 2 == 0 then rgb(255, 176, 200) else rgb(255, 206, 222), "egg")
			end
		end
		pin("Brooch", Vector3.new(0.36, 0.36, 0.3), 0, 0.12, rgb(255, 206, 72), "egg")
	else
		for flower = 0, 10 do
			local x, y = (flower % 4 - 1.5) * 0.46, 0.45 - flower // 4 * 0.52 - flower % 2 * 0.2
			pin("Flower", Vector3.new(0.38, 0.38, 0.12), x, y, if flower % 2 == 0 then rgb(255, 90, 110) else WHITE, "egg")
			pin("FlowerDot", Vector3.new(0.14, 0.14, 0.18), x, y, if flower % 2 == 0 then rgb(255, 232, 110) else rgb(255, 110, 130), "egg")
		end
		onHead("CapButton", Vector3.new(0.16, 0.1, 0.16), 0, 0.78, 0.02, WHITE)
		onHead("Beard", Vector3.new(0.9, 0.34, 0.6), 0, -0.44, -0.18, hair)
	end
end

-- Kellékek: { méret, hely, szín, forma }. A kézbe valók a kézhez, a Foot = true a talphoz képest.
local v3 = Vector3.new
local HOLDS = {
	cookie = { { v3(0.25, 1.1, 1.1), v3(0, -0.3, -0.5), rgb(198, 134, 76), "tube" } },
	crayon = { { v3(0.3, 1.5, 0.3), v3(0, -0.3, -0.5), rgb(236, 64, 74) } },
	phone = { { v3(0.7, 1.2, 0.16), v3(0, -0.3, -0.5), rgb(120, 220, 255) } },
	balloon = { { v3(1.5, 1.7, 1.5), v3(0, -0.4, -1), rgb(74, 160, 255), "egg" }, { v3(0.3, 0.3, 0.3), v3(0, 0.45, -1), rgb(50, 120, 220), "egg" } },
	cheese = { { v3(1.1, 0.8, 1.3), v3(0, -0.3, -0.8), rgb(255, 212, 72) }, { v3(1.14, 0.3, 0.3), v3(0, -0.2, -0.6), rgb(226, 170, 40), "egg" } },
	mic = { { v3(0.24, 1.2, 0.24), v3(0, 0, -0.5), INK }, { v3(0.6, 0.6, 0.6), v3(0, 0.7, -0.5), rgb(200, 206, 220), "egg" } },
	roll = { { v3(1, 1.1, 1.1), v3(0, -0.3, -0.8), WHITE, "tube" }, { v3(0.8, 2.2, 0.08), v3(0, -1.2, -1.3), WHITE } },
	teeth = { { v3(0.9, 0.3, 0.5), v3(0, -0.2, -0.7), rgb(255, 140, 150), "egg" }, { v3(0.8, 0.24, 0.5), v3(0, -0.42, -0.74), WHITE }, { v3(0.9, 0.3, 0.5), v3(0, -0.66, -0.7), rgb(255, 140, 150), "egg" } },
	candy = { { v3(0.9, 0.8, 0.8), v3(0, -0.2, -0.8), rgb(255, 96, 150), "egg" }, { v3(0.7, 0.5, 0.2), v3(0.6, -0.2, -0.8), rgb(255, 200, 220), "egg" }, { v3(0.7, 0.5, 0.2), v3(-0.6, -0.2, -0.8), rgb(255, 200, 220), "egg" } },
	raccoon = {
		{ v3(1.5, 1.5, 1.3), v3(0.3, -0.2, -1.1), rgb(140, 140, 156), "egg" }, { v3(1.3, 1.1, 1.1), v3(0.3, 0.9, -1.2), rgb(166, 166, 182), "egg" },
		{ v3(1.1, 0.4, 0.3), v3(0.3, 0.95, -1.68), INK, "egg" }, { v3(0.2, 0.2, 0.2), v3(0.05, 0.98, -1.82), WHITE, "egg" }, { v3(0.2, 0.2, 0.2), v3(0.55, 0.98, -1.82), WHITE, "egg" },
		{ v3(0.4, 0.5, 0.2), v3(-0.15, 1.45, -1.2), rgb(110, 110, 126), "egg" }, { v3(0.4, 0.5, 0.2), v3(0.75, 1.45, -1.2), rgb(110, 110, 126), "egg" }, { v3(0.5, 1.6, 0.5), v3(1.1, -0.7, -0.9), rgb(90, 88, 104), "egg" },
	},
	board = { Foot = true, { v3(1.5, 0.2, 4), v3(0, 0.1, 0), rgb(255, 120, 72), "egg" }, { v3(1.4, 0.4, 0.4), v3(0, -0.12, 1.2), INK, "tube" }, { v3(1.4, 0.4, 0.4), v3(0, -0.12, -1.2), INK, "tube" } },
	scooter = {
		Foot = true, { v3(1.3, 0.4, 4), v3(0, 0.6, -0.2), rgb(236, 74, 84), "egg" }, { v3(0.35, 1.3, 1.3), v3(0, 0.5, -2), INK, "tube" }, { v3(0.35, 1.3, 1.3), v3(0, 0.5, 1.5), INK, "tube" },
		{ v3(1, 2.4, 0.4), v3(0, 1.7, -1.7), rgb(236, 74, 84), "egg" }, { v3(2.2, 0.2, 0.2), v3(0, 2.9, -1.6), INK }, { v3(0.6, 0.6, 0.4), v3(0, 2.5, -1.95), rgb(255, 244, 190), "egg" },
	},
	grill = {
		Foot = true, { v3(2.8, 1.4, 2.2), v3(0, 1.7, -2.4), INK, "egg" }, { v3(2.6, 0.16, 2), v3(0, 2.1, -2.4), rgb(255, 130, 50), "egg" }, { v3(0.25, 1.6, 0.25), v3(-0.8, 0.8, -2.4), INK }, { v3(0.25, 1.6, 0.25), v3(0.8, 0.8, -2.4), INK },
		{ v3(0.9, 0.3, 0.6), v3(-0.5, 2.3, -2.5), rgb(156, 80, 50), "egg" }, { v3(0.9, 0.3, 0.6), v3(0.5, 2.3, -2.2), rgb(156, 80, 50), "egg" },
		{ v3(0.9, 0.8, 0.9), v3(0.2, 3.5, -2.4), rgb(226, 226, 232), "egg" }, { v3(1.2, 1.1, 1.2), v3(-0.2, 4.6, -2.5), rgb(236, 236, 240), "egg" },
	},
}

-- Milyen magasan van a gyökér a talp fölött
local function footHeight(model, root): number
	local lowest = root.Size.Y / 2 + 2
	for _, name in { "LeftFoot", "RightFoot" } do
		local foot = model:FindFirstChild(name)
		if foot then
			lowest = math.max(lowest, root.Position.Y - foot.Position.Y + foot.Size.Y / 2)
		end
	end
	return lowest
end

-- kind: "mom", "dad", "grandpa", "bob", "grandma"; a family szám adja a bőr- és hajszínt
function Figures.new(kind: string, name: string, family: number, position: Vector3, parent: Instance)
	local base = loadTemplate()
	local model = if base then base:Clone() else simpleRig()
	local look = LOOKS[kind]
	for _, class in { "BodyColors", "LocalScript", "Script" } do
		local extra = model:FindFirstChildOfClass(class)
		if extra then
			extra:Destroy()
		end
	end
	local self = setmetatable({ model = model, happy = {}, sad = {}, tracks = {}, held = {}, shade = nil, posed = false }, Figure)
	self.root = model:FindFirstChild("HumanoidRootPart")
	self.humanoid = model:FindFirstChildOfClass("Humanoid")
	self.head = model:FindFirstChild("Head")
	self.fullSize = look.scale
	model.PrimaryPart = self.root
	for _, child in self.head:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	model.Name = name
	self.humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	self.humanoid.BreakJointsOnDeath = false
	self.humanoid.AutomaticScalingEnabled = false
	dress(self, kind, look, SKINS[(family - 1) % #SKINS + 1], HAIRS[(family * 2 + #kind) % #HAIRS + 1])
	Figures.setGroup(model, "Family")

	local bubble = Instance.new("BillboardGui")
	bubble.Name = "Bubble"
	bubble.Size = UDim2.new(0, 170, 0, 62)
	bubble.StudsOffset = Vector3.new(0, 3.4, 0)
	bubble.MaxDistance = 110
	bubble.AlwaysOnTop = true
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Size = UDim2.new(1, 0, 1, 0)
	text.BackgroundColor3 = WHITE
	text.BackgroundTransparency = 0.05
	text.TextColor3 = INK
	text.Font = Enum.Font.FredokaOne
	text.TextSize = 18
	text.TextWrapped = true
	text.Text = ""
	text.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = text
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = text
	text.Parent = bubble
	bubble.Parent = self.head
	self.bubble = text
	self.stroke = stroke

	self:face("happy")
	self.root.Anchored = true
	self:resize(1)
	model:PivotTo(CFrame.new(position.X, position.Y + self.height, position.Z))
	model.Parent = parent
	self.root.Anchored = false
	return self
end

-- factor: 1 = rendes méret, kisebb szám = összement
function Figure:resize(factor: number)
	if self.factor == factor then
		return
	end
	local foot = if self.factor then self:foot() else nil
	self.factor = factor
	self.model:ScaleTo(self.fullSize * factor)
	-- Csak egyszer mérjük meg, álló helyzetben: járás közben a láb máshol van.
	self.unit = self.unit or footHeight(self.model, self.root) / factor
	self.height = self.unit * factor
	self.model:SetAttribute("Height", self.height)
	self.humanoid.HipHeight = self.height - self.root.Size.Y / 2
	if foot then -- a talpa maradjon a földön
		self.model:PivotTo(self.root.CFrame + (foot + Vector3.new(0, self.height, 0) - self.root.Position))
	end
end

function Figure:face(mood: string)
	for _, part in self.happy do
		part.Transparency = if mood == "sad" then 1 else 0
	end
	for _, part in self.sad do
		part.Transparency = if mood == "sad" then 0 else 1
	end
end

-- Buborék; naughty: piros keret
function Figure:say(text: string?, naughty: boolean?)
	self.bubble.Text = text or ""
	self.bubble.Visible = text ~= nil
	self.stroke.Color = if naughty then rgb(240, 50, 60) else INK
end

function Figure:hold(kind: string?)
	for _, part in self.held do
		part:Destroy()
	end
	self.held = {}
	local look = kind and HOLDS[kind]
	if not look then
		return
	end
	local base = if look.Foot then self.root else self.model:FindFirstChild("RightHand")
	if not base then
		return
	end
	local k = self.fullSize
	local down = if look.Foot then self.height else 0
	for _, piece in ipairs(look) do
		local part = attach(self.model, base, "Held", piece[1] * k, CFrame.new(piece[2].X * k, piece[2].Y * k - down, piece[2].Z * k), piece[3], piece[4])
		part.CollisionGroup = "Family"
		table.insert(self.held, part)
	end
end

-- Lámpaernyő a fejre: "I am a lamp."
function Figure:lamp(on: boolean)
	if self.shade then
		self.shade:Destroy()
		self.shade = nil
	end
	if on then
		local k = self.head.Size.Y
		self.shade = attach(self.model, self.head, "Lampshade", Vector3.new(1.5 * k, 2 * k, 2 * k), CFrame.new(0, 0.5 * k, 0) * UP, rgb(255, 224, 140), "tube", Enum.Material.Neon)
		self.shade.CollisionGroup = "Family"
	end
end

function Figure:track(name: string?)
	for key, track in self.tracks do
		if key ~= name and track.IsPlaying then
			track:Stop(0.2)
		end
	end
	if not name then
		return
	end
	if not self.tracks[name] then
		local animator = self.humanoid:FindFirstChildOfClass("Animator")
		local animation = Instance.new("Animation")
		animation.AnimationId = TRACKS[name]
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if not ok or not track then
			return
		end
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = true
		self.tracks[name] = track
	end
	self.tracks[name]:Play(0.2)
end

-- Beáll egy helyre, és ott csinálja a mozdulatot. A foot a talp helye; lie: a frame maga a gyökér.
function Figure:pose(act: string, foot: CFrame, lie: boolean?)
	local home = if lie then foot else foot + Vector3.new(0, self.height, 0)
	self.posed = true
	self.home = home
	self.humanoid:MoveTo(home.Position)
	self.root.Anchored = true
	self.model:PivotTo(home)
	self.model:SetAttribute("Home", home)
	self.model:SetAttribute("Act", act)
end

-- Újra járhat; a stand járható hely a földön
function Figure:free(stand: Vector3?)
	self:track(nil)
	self:hold(nil)
	self:lamp(false)
	if not self.posed then
		return
	end
	local center = self.home.Position
	self.posed = false
	self.model:SetAttribute("Act", nil)
	local spot = stand or center - Vector3.new(0, self.height, 0)
	self.model:PivotTo(CFrame.new(spot.X, spot.Y + self.height, spot.Z))
	self.root.Anchored = false
	pcall(function()
		self.root:SetNetworkOwner(nil)
	end)
end

function Figure:foot(): Vector3
	local center = if self.posed then self.home.Position else self.root.Position
	return center - Vector3.new(0, self.height, 0)
end

function Figures.prepare()
	task.spawn(loadTemplate)
end

return Figures
