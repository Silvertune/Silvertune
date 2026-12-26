--!nonstrict
-- Wrongwick: a tér, az óratorony, tíz ház, az utcák, a lámpák és az erdő.
-- A talaj teteje y = 0. A házak eleje a tér felé néz.

local Shapes = require(script.Parent:WaitForChild("Shapes"))

local Map = {}

local M = Enum.Material
local rgb = Color3.fromRGB
local WHITE = rgb(240, 234, 226)
local STONE = rgb(134, 128, 138)
local DARK = rgb(44, 40, 52)
local WOOD = rgb(112, 80, 60)
local GLOW = rgb(255, 206, 130)

local WALLS = { rgb(214, 132, 120), rgb(126, 168, 176), rgb(226, 190, 124), rgb(158, 140, 190), rgb(144, 178, 130) }
local ROOFS = { rgb(92, 58, 70), rgb(62, 66, 92), rgb(104, 70, 58) }
Map.DoorColors = {
	rgb(200, 58, 62), rgb(58, 104, 190), rgb(240, 186, 60), rgb(66, 146, 90), rgb(150, 78, 176),
	rgb(236, 122, 54), rgb(70, 180, 186), rgb(232, 120, 164), rgb(240, 238, 230), rgb(50, 48, 60),
}

-- x, z, merre néz az eleje (fok): 0 = -Z felé
local HOUSES = {
	{ -42, -62, 180 }, { 0, -62, 180 }, { 42, -62, 180 },
	{ 62, -21, 90 }, { 62, 21, 90 },
	{ 42, 62, 0 }, { 0, 62, 0 }, { -42, 62, 0 },
	{ -62, 21, -90 }, { -62, -21, -90 },
}

local LAMPS = {
	{ 24, 24 }, { -24, 24 }, { 24, -24 }, { -24, -24 }, { 50, 0 }, { -50, 0 },
	{ 21, 50 }, { -21, 50 }, { 21, -50 }, { -21, -50 }, { 50, 50 }, { -50, 50 }, { 50, -50 }, { -50, -50 },
}

local TREES = { { 30, 12 }, { -30, -12 }, { 12, 31 }, { -12, -31 }, { -31, 13 }, { 31, -13 }, { 24, 68 }, { -24, -68 }, { 68, 42 }, { -68, -42 }, { -22, 68 }, { 22, -68 }, { 68, -44 }, { -68, 44 } }

local function light(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local lamp = Instance.new("PointLight")
	lamp.Color = color
	lamp.Range = range
	lamp.Brightness = brightness
	lamp.Shadows = false
	lamp.Parent = parent
	return lamp
end

local function sign(part: BasePart, face: Enum.NormalId, textSize: number): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.PixelsPerStud = 40
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.Parent = part
	local text = Instance.new("TextLabel")
	text.Name = "SignText"
	text.Size = UDim2.new(1, 0, 1, 0)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextSize = textSize
	text.TextColor3 = WHITE
	text.TextWrapped = true
	text.Text = ""
	text.Parent = gui
	return text
end

local function buildHouse(parent: Instance, index: number, x: number, z: number, degrees: number)
	local folder = Instance.new("Folder")
	folder.Name = "House" .. index
	folder.Parent = parent
	local origin = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(degrees), 0)
	local wall = WALLS[(index - 1) % #WALLS + 1]
	local roof = ROOFS[(index - 1) % #ROOFS + 1]
	local trim = WHITE:Lerp(wall, 0.15)
	local sideways = math.abs(degrees) == 90

	local function deco(name, size, px, py, pz, color, material, turn: CFrame?)
		return Shapes.tilted(folder, name, size, origin * CFrame.new(px, py, pz) * (turn or CFrame.new(0, 0, 0)), color, material)
	end
	local function hull(size, px, py, pz)
		local real = if sideways then Vector3.new(size.Z, size.Y, size.X) else size
		return Shapes.hull(folder, "Hull", real, origin * Vector3.new(px, py, pz))
	end

	hull(Vector3.new(16, 16, 12), 0, 8, 0)
	deco("Base", Vector3.new(16.6, 1, 12.6), 0, 0.5, 0, STONE, M.Cobblestone)
	-- A kamera csak a látható ÉS tömör elemeknél áll meg, ezért a falak és a tető is tömör.
	local function solid(part: BasePart)
		part.CanCollide = true
		part.CanQuery = true
	end
	solid(deco("Walls", Vector3.new(16, 9.2, 12), 0, 5.6, 0, wall, M.WoodPlanks))
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			deco("Corner", Vector3.new(0.7, 9.3, 0.7), sx * 7.85, 5.6, sz * 5.85, trim)
		end
	end

	-- Nyeregtető: két ferde lap, alattuk ékek töltik ki az oromfalat.
	local slope = math.atan(5 / 7)
	for _, side in { -1, 1 } do
		solid(deco("Roof", Vector3.new(18, 0.6, 9), 0, 12.65, side * 3.6, roof, M.Slate, CFrame.Angles(side * slope, 0, 0)))
		deco("Eave", Vector3.new(18.1, 0.5, 0.4), 0, 10.1, side * 7.3, trim)
		Shapes.wedge(folder, "Gable", Vector3.new(15.9, 5, 6), origin * CFrame.new(0, 12.6, side * 3) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0), wall, M.WoodPlanks)
	end
	deco("Ridge", Vector3.new(18.2, 0.5, 0.8), 0, 15.35, 0, roof:Lerp(DARK, 0.4))
	deco("Chimney", Vector3.new(2, 6, 2), 5, 15, 2.5, rgb(140, 86, 78), M.Brick)
	deco("ChimneyTop", Vector3.new(2.5, 0.5, 2.5), 5, 18.1, 2.5, STONE)

	local windows = {}
	local function window(px, py, pz, turn: CFrame)
		local frame = CFrame.new(px, py, pz) * turn
		local function piece(name, size, ox, oy, oz, color, material)
			return Shapes.tilted(folder, name, size, origin * frame * CFrame.new(ox, oy, oz), color, material)
		end
		piece("WindowFrame", Vector3.new(3.4, 3.8, 0.3), 0, 0, -0.1, trim)
		table.insert(windows, piece("Window", Vector3.new(2.8, 3.2, 0.3), 0, 0, -0.18, GLOW, M.Neon))
		piece("WindowBar", Vector3.new(0.2, 3.2, 0.3), 0, 0, -0.26, trim)
		piece("WindowBar", Vector3.new(2.8, 0.2, 0.3), 0, 0.2, -0.26, trim)
		for _, side in { -1, 1 } do
			piece("Shutter", Vector3.new(1, 3.8, 0.25), side * 2.25, 0, -0.15, roof)
		end
		piece("FlowerBox", Vector3.new(3.4, 0.6, 0.8), 0, -2.2, -0.5, WOOD, M.Wood)
		for flower = -1, 1 do
			Shapes.egg(folder, "Flower", Vector3.new(1, 0.7, 0.8), Vector3.new(0, 0, 0), if flower == 0 then rgb(240, 150, 170) else rgb(96, 142, 84)).CFrame = origin * frame * CFrame.new(flower, -1.75, -0.5)
		end
	end
	window(-5, 5.8, -6, CFrame.new(0, 0, 0))
	window(5, 5.8, -6, CFrame.new(0, 0, 0))
	window(8, 5.8, 0, CFrame.Angles(0, math.rad(-90), 0))
	window(-8, 5.8, 0, CFrame.Angles(0, math.rad(90), 0))

	-- Bejárat
	deco("DoorFrame", Vector3.new(4.8, 7.6, 0.4), 0, 4.6, -6.05, trim)
	local door = deco("Door", Vector3.new(3.8, 6.8, 0.4), 0, 4.3, -6.25, Map.DoorColors[index], M.Wood)
	for _, py in { 2.6, 5.6 } do
		deco("DoorPanel", Vector3.new(2.6, 2.2, 0.1), 0, py, -6.47, Map.DoorColors[index]:Lerp(DARK, 0.25)).Name = "DoorPanel"
	end
	deco("Knocker", Vector3.new(0.7, 0.9, 0.3), 0, 6.95, -6.5, rgb(214, 176, 92), M.Metal)
	deco("Knob", Vector3.new(0.4, 0.4, 0.4), 1.4, 4.1, -6.6, rgb(214, 176, 92), M.Metal)
	deco("Step", Vector3.new(6, 0.8, 3), 0, 0.4, -7.6, STONE, M.Cobblestone)
	deco("PorchRoof", Vector3.new(6.4, 0.4, 3.6), 0, 9.1, -7.6, roof, M.Slate, CFrame.Angles(math.rad(-12), 0, 0))
	for _, side in { -1, 1 } do
		deco("PorchPost", Vector3.new(0.4, 8, 0.4), side * 2.9, 4.8, -8.9, trim)
	end
	local lantern = deco("PorchLamp", Vector3.new(0.6, 0.9, 0.6), 2.9, 6.6, -6.7, GLOW, M.Neon)
	light(lantern, GLOW, 14, 0.8)
	local plate = deco("NumberPlate", Vector3.new(1.8, 1.3, 0.2), -3.2, 7.2, -6.55, DARK)
	local number = sign(plate, Enum.NormalId.Front, 44)
	number.Text = tostring(index)

	-- Előkert: ösvény, sövény, postaláda
	deco("Path", Vector3.new(4, 0.24, 7), 0, 0.12, -11, rgb(170, 158, 150), M.Cobblestone)
	for _, side in { -1, 1 } do
		deco("Hedge", Vector3.new(6, 2.4, 1.6), side * 5.4, 1.2, -10.6, rgb(70, 108, 72), M.Grass)
		hull(Vector3.new(6, 6, 1.6), side * 5.4, 3, -10.6)
	end
	deco("MailPost", Vector3.new(0.3, 3, 0.3), 3.2, 1.5, -12.6, WOOD, M.Wood)
	deco("Mailbox", Vector3.new(1.2, 1, 1.8), 3.2, 3.3, -12.6, Map.DoorColors[index])

	-- A kopogás: a láthatatlan kilincs elöl van, hogy a fal ne takarja.
	local handle = deco("Handle", Vector3.new(1, 1, 1), 0, 4, -8, WHITE)
	handle.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Knock"
	prompt.ObjectText = "Door"
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Enabled = false
	prompt.Parent = handle

	return { door = door, folder = folder, prompt = prompt, number = number, windows = windows, front = origin * Vector3.new(0, 3, -14) }
end

local function buildLamp(parent: Instance, index: number, x: number, z: number)
	local folder = Instance.new("Folder")
	folder.Name = "Lamp" .. index
	folder.Parent = parent
	Shapes.hull(folder, "Hull", Vector3.new(1, 12, 1), Vector3.new(x, 6, z))
	Shapes.rod(folder, "Foot", "y", 0.8, 2, Vector3.new(x, 0.4, z), DARK, M.Metal)
	Shapes.rod(folder, "Pole", "y", 11, 0.5, Vector3.new(x, 5.5, z), DARK, M.Metal)
	Shapes.rod(folder, "Collar", "y", 0.3, 1.8, Vector3.new(x, 10.9, z), DARK, M.Metal)
	local bulb = Shapes.rod(folder, "Bulb", "y", 1.8, 1.4, Vector3.new(x, 11.9, z), GLOW, M.Neon)
	Shapes.rod(folder, "Cap", "y", 0.4, 2.2, Vector3.new(x, 13, z), DARK, M.Metal)
	Shapes.egg(folder, "Tip", Vector3.new(0.7, 1, 0.7), Vector3.new(x, 13.5, z), DARK, M.Metal)
	local halo = Shapes.egg(folder, "Halo", Vector3.new(4.6, 4.6, 4.6), Vector3.new(x, 11.9, z), GLOW, M.Neon)
	halo.Transparency = 0.86
	halo.CastShadow = false
	local glow = light(bulb, GLOW, 24, 1.6)
	-- Fényfolt a földön: pontosan mutatja, meddig veszélyes a fény.
	local pool = Shapes.rod(folder, "Pool", "y", 0.1, 22, Vector3.new(x, 0.34, z), GLOW, M.Neon)
	pool.Transparency = 1
	pool.CastShadow = false
	return { position = Vector3.new(x, 3, z), bulb = bulb, halo = halo, light = glow, pool = pool }
end

local function buildTree(parent: Instance, x: number, z: number, size: number, dark: number)
	local leaf = rgb(92, 128, 84):Lerp(rgb(26, 30, 48), dark)
	local lift = if dark < 0.5 then 2.5 else 0 -- a városban ne lógjon a lomb a játékosok kamerája elé
	Shapes.rod(parent, "Trunk", "y", 6 * size + lift, 1.4 * size, Vector3.new(x, 3 * size + lift / 2, z), WOOD:Lerp(DARK, dark), M.Wood)
	Shapes.egg(parent, "Leaves", Vector3.new(9, 7, 9) * size, Vector3.new(x, 8 * size + lift, z), leaf)
	Shapes.egg(parent, "Leaves", Vector3.new(6.5, 6, 6.5) * size, Vector3.new(x + 1 * size, 11 * size + lift, z - 0.8 * size), leaf:Lerp(WHITE, 0.07))
	if dark < 0.5 then -- csak a városban álló fák kapnak több lombot, az erdő messze van
		for clump = 1, 5 do
			local angle = clump * 1.26 + x
			Shapes.egg(parent, "Leaves", Vector3.new(4.6, 4, 4.6) * size, Vector3.new(x + math.cos(angle) * 3.4 * size, (7.4 + clump % 3 * 1.5) * size + lift, z + math.sin(angle) * 3.4 * size), leaf:Lerp(if clump % 2 == 0 then rgb(150, 160, 90) else DARK, 0.16))
		end
	end
end

local function buildTower(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "ClockTower"
	folder.Parent = parent
	local brick = rgb(122, 104, 118)
	Shapes.hull(folder, "Hull", Vector3.new(10, 25, 10), Vector3.new(0, 12.5, 0))
	Shapes.deco(folder, "Foot", Vector3.new(12, 2, 12), Vector3.new(0, 1, 0), STONE, M.Cobblestone)
	Shapes.box(folder, "Shaft", Vector3.new(9, 24, 9), Vector3.new(0, 13, 0), brick, M.Brick)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Shapes.deco(folder, "Edge", Vector3.new(1.2, 24, 1.2), Vector3.new(sx * 4.4, 13, sz * 4.4), STONE)
		end
	end
	for level = 1, 2 do
		for _, side in { -1, 1 } do
			Shapes.deco(folder, "Slit", Vector3.new(1.4, 3.4, 0.3), Vector3.new(0, 4 + level * 7, side * 4.55), GLOW, M.Neon)
			Shapes.deco(folder, "Slit", Vector3.new(0.3, 3.4, 1.4), Vector3.new(side * 4.55, 4 + level * 7, 0), GLOW, M.Neon)
		end
	end

	-- Erkély: innen nézik tovább a játékot, akiket elvittek.
	Shapes.box(folder, "Gallery", Vector3.new(19, 1, 19), Vector3.new(0, 25.5, 0), STONE, M.Cobblestone)
	for _, side in { -1, 1 } do
		Shapes.hull(folder, "Rail", Vector3.new(19, 12, 0.6), Vector3.new(0, 32, side * 9.4))
		Shapes.hull(folder, "Rail", Vector3.new(0.6, 12, 19), Vector3.new(side * 9.4, 32, 0))
		Shapes.deco(folder, "RailTop", Vector3.new(19.4, 0.4, 0.6), Vector3.new(0, 28.8, side * 9.3), DARK)
		Shapes.deco(folder, "RailTop", Vector3.new(0.6, 0.4, 19.4), Vector3.new(side * 9.3, 28.8, 0), DARK)
		for post = -4, 4 do
			Shapes.deco(folder, "RailPost", Vector3.new(0.3, 2.8, 0.3), Vector3.new(post * 2.3, 27.3, side * 9.3), DARK)
			Shapes.deco(folder, "RailPost", Vector3.new(0.3, 2.8, 0.3), Vector3.new(side * 9.3, 27.3, post * 2.3), DARK)
		end
	end

	Shapes.hull(folder, "Hull", Vector3.new(9, 14, 9), Vector3.new(0, 33, 0))
	Shapes.box(folder, "Belfry", Vector3.new(9, 13, 9), Vector3.new(0, 32.5, 0), brick, M.Brick)
	local faces = {}
	for quarter = 0, 3 do
		local side = CFrame.new(0, 34.5, 0) * CFrame.Angles(0, math.rad(quarter * 90), 0)
		local function face(name, size, frame, color, material)
			return Shapes.tilted(folder, name, size, side * frame, color, material)
		end
		local lying = CFrame.Angles(0, math.rad(90), 0)
		local ring = face("ClockRing", Vector3.new(0.3, 7.6, 7.6), CFrame.new(0, 0, -4.6) * lying, DARK, M.Metal)
		ring.Shape = Enum.PartType.Cylinder
		local dial = face("ClockFace", Vector3.new(0.3, 6.8, 6.8), CFrame.new(0, 0, -4.75) * lying, rgb(255, 236, 190), M.Neon)
		dial.Shape = Enum.PartType.Cylinder
		table.insert(faces, dial)
		for hour = 0, 11 do
			local turn = CFrame.Angles(0, 0, math.rad(hour * 30))
			face("ClockMark", Vector3.new(0.22, if hour % 3 == 0 then 0.9 else 0.5, 0.2), CFrame.new(0, 0, -4.9) * turn * CFrame.new(0, 2.8, 0), DARK)
		end
		-- Mindig 8 óra van.
		face("ClockHand", Vector3.new(0.4, 2, 0.2), CFrame.new(0, 0, -5) * CFrame.Angles(0, 0, math.rad(-120)) * CFrame.new(0, 0.8, 0), DARK)
		face("ClockHand", Vector3.new(0.28, 2.8, 0.2), CFrame.new(0, 0, -5.05) * CFrame.new(0, 1.2, 0), DARK)
	end
	for step = 0, 4 do
		local width = 11 - step * 2.1
		Shapes.deco(folder, "Spire", Vector3.new(width, 1.6, width), Vector3.new(0, 39.8 + step * 1.6, 0), rgb(62, 66, 92):Lerp(DARK, step % 2 * 0.3), M.Slate)
	end
	Shapes.rod(folder, "Spike", "y", 4, 0.4, Vector3.new(0, 49, 0), rgb(214, 176, 92), M.Metal)
	return faces
end

local function buildBoard(parent: Instance, boards, z: number, degrees: number)
	local origin = CFrame.new(0, 0, z) * CFrame.Angles(0, math.rad(degrees), 0)
	for _, side in { -1, 1 } do
		Shapes.tilted(parent, "BoardPost", Vector3.new(0.6, 9, 0.6), origin * CFrame.new(side * 5.4, 4.5, 0), WOOD, M.Wood)
	end
	Shapes.tilted(parent, "BoardFrame", Vector3.new(11.6, 5.4, 0.5), origin * CFrame.new(0, 6.6, 0), WOOD, M.Wood)
	Shapes.hull(parent, "Hull", Vector3.new(11.6, 9, 1), origin * Vector3.new(0, 4.5, 0))
	-- Mindkét oldaláról olvasható
	for _, turn in { 0, math.pi } do
		local panel = Shapes.tilted(parent, "RuleBoard", Vector3.new(10.8, 4.6, 0.3), origin * CFrame.Angles(0, turn, 0) * CFrame.new(0, 6.6, -0.25), rgb(38, 46, 44))
		local text = sign(panel, Enum.NormalId.Front, 58)
		text.Text = "WELCOME TO WRONGWICK"
		table.insert(boards, text)
	end
end

function Map.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Map"
	folder.Parent = parent

	local map = { folder = folder, houses = {}, lamps = {}, boards = {}, letterSpots = {}, walkPoints = {} }

	-- Talaj, utak, tér
	Shapes.box(folder, "Ground", Vector3.new(420, 4, 420), Vector3.new(0, -2, 0), rgb(84, 108, 78), M.Grass)
	local asphalt = rgb(78, 74, 88)
	for _, side in { -1, 1 } do
		Shapes.deco(folder, "Road", Vector3.new(96, 0.1, 12), Vector3.new(0, 0.05, side * 42), asphalt, M.Concrete)
		Shapes.deco(folder, "Road", Vector3.new(12, 0.1, 72), Vector3.new(side * 42, 0.05, 0), asphalt, M.Concrete)
		Shapes.deco(folder, "Road", Vector3.new(12, 0.12, 20), Vector3.new(0, 0.06, side * 27), asphalt, M.Concrete)
		Shapes.deco(folder, "Road", Vector3.new(20, 0.12, 12), Vector3.new(side * 27, 0.06, 0), asphalt, M.Concrete)
		Shapes.deco(folder, "Sidewalk", Vector3.new(103, 0.3, 3), Vector3.new(0, 0.15, side * 50), STONE, M.Concrete)
		Shapes.deco(folder, "Sidewalk", Vector3.new(3, 0.3, 97), Vector3.new(side * 50, 0.15, 0), STONE, M.Concrete)
		for dash = -4, 4 do
			Shapes.deco(folder, "Line", Vector3.new(4, 0.06, 0.5), Vector3.new(dash * 9, 0.13, side * 42), WHITE)
			Shapes.deco(folder, "Line", Vector3.new(0.5, 0.06, 4), Vector3.new(side * 42, 0.13, dash * 8), WHITE)
		end
	end
	Shapes.rod(folder, "PlazaRim", "y", 0.24, 42, Vector3.new(0, 0.12, 0), DARK, M.Cobblestone)
	Shapes.rod(folder, "Plaza", "y", 0.32, 39, Vector3.new(0, 0.16, 0), rgb(156, 142, 148), M.Cobblestone)

	map.clockFaces = buildTower(folder)
	for index, spot in HOUSES do
		map.houses[index] = buildHouse(folder, index, spot[1], spot[2], spot[3])
	end
	for index, spot in LAMPS do
		map.lamps[index] = buildLamp(folder, index, spot[1], spot[2])
	end
	buildBoard(folder, map.boards, -19, 180)
	buildBoard(folder, map.boards, 19, 0)

	for _, spot in TREES do
		buildTree(folder, spot[1], spot[2], 1, 0.15)
		Shapes.hull(folder, "Hull", Vector3.new(1.6, 10, 1.6), Vector3.new(spot[1], 5, spot[2]))
	end
	for _, side in { -1, 1 } do
		for _, x in { -11, 11 } do
			Shapes.deco(folder, "BenchSeat", Vector3.new(5, 0.4, 1.6), Vector3.new(x, 1.8, side * 14), WOOD, M.Wood)
			Shapes.deco(folder, "BenchBack", Vector3.new(5, 1.6, 0.3), Vector3.new(x, 3, side * 14.8), WOOD, M.Wood)
			Shapes.deco(folder, "BenchLeg", Vector3.new(4.4, 1.6, 0.4), Vector3.new(x, 0.9, side * 14), DARK, M.Metal)
			Shapes.hull(folder, "Hull", Vector3.new(5, 3.4, 1.6), Vector3.new(x, 1.7, side * 14.2))
		end
	end

	-- Fűcsomók és lehullott levelek, az utakon és a házakon kívül
	for index = 1, 70 do
		local angle = index * 2.4
		local far = 23 + index * 37 % 11
		local x, z = math.cos(angle) * far, math.sin(angle) * far
		if math.abs(x) > 7 and math.abs(z) > 7 and math.abs(x) < 35 and math.abs(z) < 35 then
			if index % 3 == 0 then
				for blade = -1, 1 do
					Shapes.tilted(folder, "Grass", Vector3.new(0.22, 1.1 - math.abs(blade) * 0.25, 0.22), CFrame.new(x + blade * 0.3, 0.4, z) * CFrame.Angles(0, angle, math.rad(-blade * 18)), rgb(104, 134, 84))
				end
			else
				Shapes.tilted(folder, "Leaf", Vector3.new(0.6, 0.06, 0.4), CFrame.new(x, 0.06, z) * CFrame.Angles(0, angle * 3, 0), if index % 2 == 0 then rgb(206, 132, 72) else rgb(180, 84, 70))
			end
		end
	end

	-- Kerítés, láthatatlan fal és a sötét erdő
	for _, side in { -1, 1 } do
		Shapes.hull(folder, "Border", Vector3.new(156, 40, 2), Vector3.new(0, 20, side * 77))
		Shapes.hull(folder, "Border", Vector3.new(2, 40, 156), Vector3.new(side * 77, 20, 0))
		for _, height in { 1.4, 3 } do
			Shapes.deco(folder, "FenceRail", Vector3.new(153, 0.3, 0.3), Vector3.new(0, height, side * 75.5), WHITE)
			Shapes.deco(folder, "FenceRail", Vector3.new(0.3, 0.3, 153), Vector3.new(side * 75.5, height, 0), WHITE)
		end
		for post = -12, 12 do
			Shapes.deco(folder, "FencePost", Vector3.new(0.7, 4.2, 0.4), Vector3.new(post * 6.2, 2.1, side * 75.5), WHITE)
			Shapes.deco(folder, "FencePost", Vector3.new(0.4, 4.2, 0.7), Vector3.new(side * 75.5, 2.1, post * 6.2), WHITE)
		end
	end
	for index = 1, 56 do
		local angle = index / 56 * math.pi * 2
		local far = 104 + (index * 37 % 5) * 9
		buildTree(folder, math.cos(angle) * far, math.sin(angle) * far, 1.7 + (index * 13 % 4) * 0.3, 0.75)
	end

	-- Ahová levél kerülhet, és ahol a szereplők járkálnak
	for _, side in { -1, 1 } do
		for _, x in { -46, -32, -12, 12, 32, 46 } do
			table.insert(map.letterSpots, Vector3.new(x, 2, side * 46))
			table.insert(map.letterSpots, Vector3.new(side * 46, 2, x * 0.8))
		end
		for _, x in { -15, 15 } do
			table.insert(map.letterSpots, Vector3.new(x, 2, side * 6))
			table.insert(map.letterSpots, Vector3.new(x * 1.4, 2, side * 32))
		end
		for _, x in { -42, -14, 14, 42 } do
			table.insert(map.walkPoints, Vector3.new(x, 3, side * 42))
			table.insert(map.walkPoints, Vector3.new(side * 42, 3, x * 0.7))
		end
		table.insert(map.walkPoints, Vector3.new(side * 13, 3, 0))
		table.insert(map.walkPoints, Vector3.new(side * 27, 3, 0))
		table.insert(map.walkPoints, Vector3.new(0, 3, side * 30))
	end

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "Spawn"
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(6, 0.2, 6)
	spawnPad.CFrame = CFrame.new(13, 0.3, 0)
	spawnPad.Transparency = 1
	spawnPad.CanCollide = false
	spawnPad.Neutral = true
	spawnPad.Duration = 0 -- ne csillogjon körülötte védőpajzs
	spawnPad.Parent = folder

	-- Kezdőhely a téren a játékos sorszáma szerint, és hely a torony erkélyén.
	function map.plazaSpot(index: number): CFrame
		local angle = index * 2.4
		return CFrame.new(math.cos(angle) * 13, 4, math.sin(angle) * 13 * 0.8) * CFrame.Angles(0, -angle, 0)
	end
	function map.gallerySpot(index: number): CFrame
		local along = (index * 3 % 13) - 6
		local side = index % 4
		local spot = if side == 0 then Vector3.new(along, 29.5, -7) elseif side == 1 then Vector3.new(7, 29.5, along) elseif side == 2 then Vector3.new(along, 29.5, 7) else Vector3.new(-7, 29.5, along)
		return CFrame.lookAt(spot, Vector3.new(spot.X * 2, 29.5, spot.Z * 2))
	end

	-- Lámpa: "on" ég, "warn" halványan jelzi, hogy mindjárt felgyullad, "off" sötét.
	function map.setLamp(lamp, state: string, showPool: boolean?)
		lamp.state = state
		lamp.light.Enabled = state ~= "off"
		lamp.light.Brightness = if state == "warn" then 0.35 else 1.6
		lamp.halo.Transparency = if state == "off" then 1 elseif state == "warn" then 0.94 else 0.86
		lamp.halo.Color = if state == "warn" then rgb(255, 90, 70) else GLOW
		lamp.bulb.Color = if state == "off" then rgb(70, 66, 80) elseif state == "warn" then rgb(190, 90, 70) else GLOW
		lamp.pool.Transparency = if not showPool or state == "off" then 1 elseif state == "warn" then 0.93 else 0.78
		lamp.pool.Color = if state == "warn" then rgb(255, 90, 70) else GLOW
	end

	function map.setBoards(text: string)
		for _, board in map.boards do
			board.Text = text
		end
	end

	function map.paintDoors(order: { number })
		for index, house in map.houses do
			local color = Map.DoorColors[order[index]]
			house.door.Color = color
			house.number.Text = tostring(order[index])
			for _, part in house.folder:GetChildren() do
				if part.Name == "DoorPanel" then
					part.Color = color:Lerp(DARK, 0.25)
				elseif part.Name == "Mailbox" then
					part.Color = color
				end
			end
		end
	end

	return map
end

return Map
