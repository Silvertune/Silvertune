--!nonstrict
-- Felépíti a házat, a bútorokat és a kertet egyszerű formákból (lásd Shapes),
-- letöltött modellek nélkül. A bútorok ütközését láthatatlan "hull" dobozok adják.
--
-- Alaprajz felülnézetből (x: nyugat -> kelet, z: észak -> dél), 80 x 60 stud:
--
--   +-----------+-----------+-----------+  z = -30
--   | Hálószoba |  Raktár   | Zeneszoba |
--   +---  ------+--[ajtó]---+------  ---+  z = -5
--   |              Folyosó              |
--   +---  ------+--       --+------  ---+  z = 5
--   |  Nappali  |  Előszoba |   Konyha  |
--   +-----------+-[bejárat]-+-----------+  z = 30
--  x = -40     -12          12          40

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shapes = require(script.Parent:WaitForChild("Shapes"))
local box, deco, tilted, hull, rod, egg = Shapes.box, Shapes.deco, Shapes.tilted, Shapes.hull, Shapes.rod, Shapes.egg

local MapBuilder = {}

local WALL_HEIGHT = 10
local WALL_THICKNESS = 1
local DOOR_HEIGHT = 8

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Színpaletta: meleg, pasztell "cuki szoba" hangulat
local WALL_COLOR = rgb(214, 180, 178)
local TRIM_COLOR = rgb(246, 236, 230)
local TRIM_SHADE_COLOR = rgb(216, 200, 196)
local CEILING_COLOR = rgb(232, 216, 208)
local FLOOR_COLOR = rgb(170, 120, 90)
local WOOD_COLOR = rgb(168, 116, 86)
local DARK_WOOD_COLOR = rgb(105, 70, 55)
local CREAM_COLOR = rgb(240, 228, 215)
local PINK_COLOR = rgb(235, 150, 175)
local DEEP_PINK_COLOR = rgb(205, 105, 138)
local SOFT_PINK_COLOR = rgb(250, 200, 215)
local LILAC_COLOR = rgb(200, 180, 235)
local MINT_COLOR = rgb(185, 225, 205)
local LEAF_COLOR = rgb(96, 142, 100)
local SILVER_COLOR = rgb(200, 205, 215)
local GOLD_COLOR = rgb(232, 190, 96)
local WHITE_COLOR = rgb(255, 255, 255)
local INK_COLOR = rgb(34, 28, 36)
local NIGHT_COLOR = rgb(26, 32, 70)
local LAMP_COLOR = rgb(255, 220, 170)
local STONE_COLOR = rgb(95, 95, 105)

local WOOD = Enum.Material.Wood
local FABRIC = Enum.Material.Fabric
local METAL = Enum.Material.Metal
local NEON = Enum.Material.Neon

-- Tapéták szobánként: alap, csík, lambéria
local PAPERS = {
	hall = { base = rgb(226, 178, 176), stripe = rgb(236, 194, 190), panel = TRIM_COLOR },
	living = { base = rgb(222, 164, 172), stripe = rgb(234, 182, 188), panel = TRIM_COLOR },
	kitchen = { base = rgb(178, 208, 192), stripe = rgb(196, 222, 206), panel = CREAM_COLOR },
	bedroom = { base = rgb(190, 172, 216), stripe = rgb(206, 190, 228), panel = TRIM_COLOR },
	music = { base = rgb(150, 92, 112), stripe = rgb(166, 106, 124), panel = rgb(120, 82, 70) },
	storage = { base = rgb(120, 112, 122), stripe = rgb(110, 102, 112), panel = rgb(98, 90, 100) },
}

export type Lamp = { part: Part, light: PointLight }

export type HideSpot = { part: Part, inside: CFrame, outside: CFrame }

export type Window = { panes: { Part }, night: { Part }, light: SurfaceLight }

export type Map = {
	folder: Folder,
	spawn: SpawnLocation,
	companionStart: CFrame,
	lamps: { Lamp },
	windows: { Window },
	cups: { Part },
	plushies: { Part },
	kitchenTable: Part,
	musicBox: Part,
	note: Part,
	pillow: Part,
	storageDoor: Part,
	frontDoorKey: Part,
	frontDoor: Part,
	calmBoxes: { Part },
	hideSpots: { HideSpot },
	secretShelf: Part,
	secretPanel: Part,
	blackBox: Part,
}

-------------------------------------------------------------------------------
-- Falak, ajtókeretek, ablakok
-------------------------------------------------------------------------------

-- Tengelyirányú fal két pont között (vagy x1 == x2, vagy z1 == z2).
-- A két oldal tapétája: "before" a kisebb, "after" a nagyobb koordináta felőli szoba; nil = külső oldal.
local function wall(parent: Instance, x1: number, z1: number, x2: number, z2: number, before: string?, after: string?)
	local length = math.abs(x2 - x1) + math.abs(z2 - z1)
	local alongX = z1 == z2
	local center = Vector3.new((x1 + x2) / 2, 0, (z1 + z2) / 2)
	local size = if alongX then Vector3.new(length, WALL_HEIGHT, WALL_THICKNESS) else Vector3.new(WALL_THICKNESS, WALL_HEIGHT, length)
	box(parent, "Wall", size, center + Vector3.new(0, WALL_HEIGHT / 2, 0), WALL_COLOR)

	for direction, name in { [-1] = before or "", [1] = after or "" } do
		local paper = PAPERS[name]
		-- Egy lap a fal felületén: hely a fal mentén, szélesség, magasság, közép, kiállás.
		local function slab(partName: string, along: number, width: number, height: number, y: number, depth: number, color: Color3, material: Enum.Material?)
			local out = direction * (WALL_THICKNESS / 2 + depth / 2)
			local slabSize = if alongX then Vector3.new(width, height, depth) else Vector3.new(depth, height, width)
			local offset = if alongX then Vector3.new(along, y, out) else Vector3.new(out, y, along)
			local part = deco(parent, partName, slabSize, center + offset, color, material)
			part.CastShadow = false
		end
		if paper then
			slab("Wallpaper", 0, length, 7, 6.5, 0.04, paper.base)
			slab("Panel", 0, length, 3, 1.5, 0.08, paper.panel)
			slab("Baseboard", 0, length, 0.7, 0.35, 0.18, paper.panel)
			slab("Rail", 0, length, 0.25, 3.1, 0.2, paper.panel)
			slab("Crown", 0, length, 0.35, 9.82, 0.35, paper.panel)
			slab("Crown", 0, length, 0.2, 9.55, 0.2, paper.panel)
			local count = math.max(1, math.floor(length / 2.5 + 0.5))
			local step = length / count
			for index = 1, count do
				local along = -length / 2 + step * (index - 0.5)
				slab("Stripe", along, 0.7, 6.3, 6.3, 0.06, paper.stripe)
				slab("PanelInset", along, step - 0.7, 1.6, 1.75, 0.11, TRIM_SHADE_COLOR:Lerp(paper.panel, 0.55))
			end
		elseif name == "" then
			-- Külső oldal: vízszintes deszkák
			for row = 0, 4 do
				slab("Siding", 0, length + 0.2, 1.9, row * 2 + 1, 0.12, rgb(196, 176, 184))
			end
		end
	end
end

-- Ajtónyílás: falrész fölötte, és keret körülötte.
local function doorway(parent: Instance, x: number, z: number, width: number, north: string?, south: string?)
	local height = WALL_HEIGHT - DOOR_HEIGHT
	box(parent, "Lintel", Vector3.new(width, height, WALL_THICKNESS), Vector3.new(x, DOOR_HEIGHT + height / 2, z), WALL_COLOR)
	for direction, name in { [-1] = north or "", [1] = south or "" } do
		local paper = PAPERS[name]
		if paper then
			deco(parent, "Wallpaper", Vector3.new(width, height, 0.04), Vector3.new(x, DOOR_HEIGHT + height / 2, z + direction * 0.52), paper.base)
			deco(parent, "Crown", Vector3.new(width, 0.35, 0.35), Vector3.new(x, 9.82, z + direction * 0.67), paper.panel)
		end
	end
	deco(parent, "DoorTrim", Vector3.new(width + 1.2, 0.55, 1.5), Vector3.new(x, DOOR_HEIGHT + 0.2, z), TRIM_COLOR)
	deco(parent, "DoorTrim", Vector3.new(width + 1.6, 0.18, 1.8), Vector3.new(x, DOOR_HEIGHT + 0.55, z), TRIM_COLOR)
	for _, side in { -1, 1 } do
		deco(parent, "DoorTrim", Vector3.new(0.6, DOOR_HEIGHT, 1.4), Vector3.new(x + side * (width / 2 + 0.05), DOOR_HEIGHT / 2, z), TRIM_COLOR)
		deco(parent, "DoorTrim", Vector3.new(0.8, 0.9, 1.6), Vector3.new(x + side * (width / 2 + 0.05), 0.45, z), TRIM_COLOR)
	end
end

local FACES = {
	["x+"] = Enum.NormalId.Right,
	["x-"] = Enum.NormalId.Left,
	["z+"] = Enum.NormalId.Back,
	["z-"] = Enum.NormalId.Front,
}

-- A szoba felé és oldalra mutató irány egy falra szerelt tárgynál.
-- facing: merre néz a szoba felé ("x+" = kelet felé, "z-" = észak felé, stb.)
local function directions(facing: string): (Vector3, Vector3, boolean)
	local alongX = facing == "z+" or facing == "z-"
	local sign = if facing == "x+" or facing == "z+" then 1 else -1
	local out = if alongX then Vector3.new(0, 0, sign) else Vector3.new(sign, 0, 0)
	local side = if alongX then Vector3.new(1, 0, 0) else Vector3.new(0, 0, 1)
	return out, side, alongX
end

-- Ablak a fal belső oldalán: éjszakai ég holddal, keret, redős függöny, és halvány kintről jövő fény.
local function window(parent: Instance, position: Vector3, facing: string, width: number, height: number): Window
	local out, side, alongX = directions(facing)
	local up = Vector3.new(0, 1, 0)
	local axis = if alongX then "x" else "z"
	local through = if alongX then "z" else "x"

	local function panel(name: string, w: number, h: number, depth: number, offset: Vector3, color: Color3, material: Enum.Material?): Part
		local size = if alongX then Vector3.new(w, h, depth) else Vector3.new(depth, h, w)
		return deco(parent, name, size, position + offset, color, material)
	end

	panel("WindowFrame", width + 0.7, height + 0.7, 0.14, out * 0.1, TRIM_COLOR)
	local sky = panel("WindowGlass", width, height, 0.12, out * 0.14, NIGHT_COLOR)
	local horizon = panel("WindowGlass", width, height * 0.35, 0.12, out * 0.15 - up * height * 0.325, rgb(58, 58, 112))
	local night = { rod(parent, "Moon", through, 0.06, height * 0.26, position + out * 0.2 + side * width * 0.27 + up * height * 0.25, rgb(255, 246, 214), NEON) }
	for index, spot in { { -0.38, 0.36 }, { -0.2, 0.12 }, { 0.08, 0.38 }, { -0.42, -0.05 }, { 0.4, -0.02 }, { 0.12, 0.02 } } do
		local size = if index % 2 == 0 then 0.07 else 0.11
		table.insert(night, panel("Star", size, size, 0.05, out * 0.2 + side * width * spot[1] + up * height * spot[2], WHITE_COLOR, NEON))
	end
	panel("WindowBar", 0.18, height, 0.14, out * 0.26, TRIM_COLOR)
	panel("WindowBar", width, 0.18, 0.14, out * 0.26, TRIM_COLOR)
	panel("WindowSill", width + 1.2, 0.2, 0.7, out * 0.35 - up * (height / 2 + 0.4), TRIM_COLOR)

	-- Függöny: egymás mellé állított hengerek adják a redőket, középen összefogva.
	rod(parent, "CurtainRod", axis, width + 3, 0.14, position + out * 0.55 + up * (height / 2 + 0.75), GOLD_COLOR, METAL)
	for _, direction in { -1, 1 } do
		egg(parent, "CurtainKnob", Vector3.new(0.3, 0.3, 0.3), position + out * 0.55 + up * (height / 2 + 0.75) + side * direction * (width / 2 + 1.5), GOLD_COLOR, METAL)
		for fold = 0, 3 do
			local along = side * direction * (width / 2 - 0.35 + fold * 0.4)
			local drop = height + 1.7 - (3 - fold) * 0.12
			rod(parent, "Curtain", "y", drop, 0.46, position + out * 0.5 + along + up * (height / 2 + 0.7 - drop / 2), if fold % 2 == 0 then SOFT_PINK_COLOR else PINK_COLOR, FABRIC)
		end
		panel("CurtainTie", 1.8, 0.22, 0.56, out * 0.5 + side * direction * (width / 2 + 0.25) - up * height * 0.2, DEEP_PINK_COLOR)
	end
	for index = 0, math.floor(width + 2) do
		local along = side * (index - math.floor(width + 2) / 2)
		egg(parent, "Valance", if alongX then Vector3.new(1.2, 0.9, 0.5) else Vector3.new(0.5, 0.9, 1.2), position + out * 0.62 + along + up * (height / 2 + 0.55), DEEP_PINK_COLOR)
	end

	-- Ugyanez az ablak kívülről: meleg fényben.
	local outside = position - out * 1.2
	local function outer(name: string, w: number, h: number, depth: number, offset: Vector3, color: Color3, material: Enum.Material?)
		deco(parent, name, if alongX then Vector3.new(w, h, depth) else Vector3.new(depth, h, w), outside + offset, color, material)
	end
	outer("OuterFrame", width + 0.8, height + 0.8, 0.2, Vector3.new(0, 0, 0), TRIM_COLOR)
	outer("OuterGlass", width, height, 0.22, out * -0.05, rgb(255, 206, 140), NEON)
	outer("OuterBar", 0.2, height, 0.24, out * -0.1, TRIM_COLOR)
	outer("OuterBar", width, 0.2, 0.24, out * -0.1, TRIM_COLOR)

	local light = Instance.new("SurfaceLight")
	light.Face = FACES[facing]
	light.Angle = 110
	light.Range = 16
	light.Brightness = 0.3
	light.Color = rgb(140, 165, 255)
	light.Parent = sky
	return { panes = { sky, horizon }, night = night, light = light }
end

-- Kép a falon: aranyozott keret, benne kis holdas táj.
local function picture(parent: Instance, position: Vector3, facing: string, color: Color3)
	local out, side, alongX = directions(facing)
	local up = Vector3.new(0, 1, 0)
	local function panel(name: string, w: number, h: number, depth: number, offset: Vector3, panelColor: Color3, material: Enum.Material?)
		deco(parent, name, if alongX then Vector3.new(w, h, depth) else Vector3.new(depth, h, w), position + offset, panelColor, material)
	end
	panel("PictureFrame", 3.2, 2.6, 0.2, out * 0.12, GOLD_COLOR, METAL)
	panel("PictureMat", 2.8, 2.2, 0.2, out * 0.15, CREAM_COLOR)
	panel("Picture", 2.4, 1.8, 0.2, out * 0.18, color)
	panel("PictureHill", 2.4, 0.5, 0.2, out * 0.2 - up * 0.65, color:Lerp(INK_COLOR, 0.45))
	panel("PictureHill", 1.3, 0.4, 0.2, out * 0.2 - up * 0.25 - side * 0.55, color:Lerp(INK_COLOR, 0.45))
	rod(parent, "PictureMoon", if alongX then "z" else "x", 0.2, 0.55, position + out * 0.21 + up * 0.4 + side * 0.6, rgb(255, 248, 220))
end

-- "E" gombos interakció egy tárgyon. Alapból kikapcsolva; a Stage kapcsolja be,
-- amikor a történetben sorra kerül.
local function addPrompt(part: Part, actionText: string, objectText: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = part
	return prompt
end
MapBuilder.addPrompt = addPrompt

local function addLight(part: Part, range: number, brightness: number): Lamp
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = LAMP_COLOR
	light.Shadows = true
	light.Parent = part
	part.CastShadow = false
	return { part = part, light = light }
end

-- Mennyezeti függőlámpa: rozetta, zsinór, világító bura szegéllyel
local function ceilingLamp(parent: Instance, x: number, z: number): Lamp
	local function ring(name: string, height: number, diameter: number, y: number, color: Color3, material: Enum.Material?): Part
		local part = rod(parent, name, "y", height, diameter, Vector3.new(x, y, z), color, material)
		part.CastShadow = false
		return part
	end
	ring("Rosette", 0.15, 2.6, WALL_HEIGHT - 0.07, TRIM_COLOR)
	ring("Rosette", 0.2, 1.2, WALL_HEIGHT - 0.2, GOLD_COLOR, METAL)
	ring("LampCord", 1.2, 0.12, WALL_HEIGHT - 0.7, DARK_WOOD_COLOR)
	ring("LampCap", 0.25, 1, WALL_HEIGHT - 1.15, GOLD_COLOR, METAL)
	ring("LampTrim", 0.14, 2.3, WALL_HEIGHT - 1.3, DEEP_PINK_COLOR)
	ring("LampTrim", 0.14, 2.7, WALL_HEIGHT - 2.05, DEEP_PINK_COLOR)
	local shade = ring("Lamp", 0.7, 2.5, WALL_HEIGHT - 1.68, LAMP_COLOR, NEON)
	return addLight(shade, 24, 0.45)
end

-------------------------------------------------------------------------------
-- Kisebb tárgyak
-------------------------------------------------------------------------------

-- Plüssmaci. facing: 1 = dél felé néz (alap), -1 = észak felé
local function plushie(parent: Instance, position: Vector3, color: Color3, facing: number?): Part
	local front = facing or 1
	local light = color:Lerp(WHITE_COLOR, 0.55)
	local body = hull(parent, "Plushie", Vector3.new(1.5, 2, 1.5), position)
	local function blob(name: string, size: Vector3, x: number, y: number, z: number, blobColor: Color3)
		egg(body, name, size, position + Vector3.new(x, y, z * front), blobColor)
	end
	blob("Body", Vector3.new(1.5, 1.7, 1.35), 0, -0.2, 0, color)
	blob("Belly", Vector3.new(1, 1.15, 0.5), 0, -0.2, 0.5, light)
	blob("Head", Vector3.new(1.55, 1.35, 1.35), 0, 1.15, 0.05, color)
	blob("Muzzle", Vector3.new(0.62, 0.46, 0.4), 0, 0.98, 0.66, light)
	blob("Nose", Vector3.new(0.2, 0.14, 0.14), 0, 1.08, 0.86, INK_COLOR)
	for _, side in { -1, 1 } do
		blob("Ear", Vector3.new(0.55, 0.55, 0.3), side * 0.56, 1.75, 0, color)
		blob("EarInside", Vector3.new(0.32, 0.32, 0.2), side * 0.56, 1.75, 0.1, light)
		blob("Eye", Vector3.new(0.17, 0.21, 0.12), side * 0.34, 1.26, 0.67, INK_COLOR)
		blob("Arm", Vector3.new(0.45, 0.95, 0.5), side * 0.74, 0.05, 0.25, color)
		blob("Leg", Vector3.new(0.6, 0.55, 0.9), side * 0.42, -0.76, 0.6, color)
		blob("Ribbon", Vector3.new(0.42, 0.3, 0.16), side * 0.2, 0.5, 0.62, DEEP_PINK_COLOR)
	end
	return body
end
MapBuilder.plushie = plushie

local function paperTag(plush: Part, facing: number)
	deco(plush, "NameTag", Vector3.new(0.7, 0.4, 0.05), plush.Position + Vector3.new(0, -0.15, facing * 0.8), rgb(250, 245, 230))
	deco(plush, "NameLine", Vector3.new(0.45, 0.05, 0.06), plush.Position + Vector3.new(0, -0.15, facing * 0.8), rgb(120, 60, 70))
end

function MapBuilder.cup(parent: Instance, position: Vector3): Part
	local part = hull(parent, "Teacup", Vector3.new(0.8, 1, 0.8), position)
	local function ring(name: string, height: number, diameter: number, y: number, color: Color3)
		rod(part, name, "y", height, diameter, position + Vector3.new(0, y, 0), color)
	end
	ring("Saucer", 0.08, 1.2, -0.45, WHITE_COLOR)
	ring("SaucerRim", 0.06, 1.3, -0.41, PINK_COLOR)
	ring("Foot", 0.12, 0.45, -0.37, WHITE_COLOR)
	ring("Bowl", 0.18, 0.62, -0.24, WHITE_COLOR)
	ring("Bowl", 0.4, 0.78, 0.02, WHITE_COLOR)
	ring("Rim", 0.08, 0.84, 0.2, PINK_COLOR)
	ring("Tea", 0.04, 0.68, 0.24, rgb(176, 104, 60))
	egg(part, "Handle", Vector3.new(0.34, 0.36, 0.12), position + Vector3.new(0.46, 0, 0), WHITE_COLOR)
	return part
end
local cup = MapBuilder.cup

-- Ezüst fogaskerék halvány fénnyel, hogy sötétben is meglásd.
function MapBuilder.gear(parent: Instance, position: Vector3): Part
	local part = hull(parent, "Gear", Vector3.new(0.9, 0.25, 0.9), position)
	rod(part, "Disc", "y", 0.2, 0.8, position, SILVER_COLOR, METAL)
	rod(part, "Hub", "y", 0.26, 0.34, position, GOLD_COLOR, METAL)
	rod(part, "Hole", "y", 0.28, 0.14, position, INK_COLOR)
	for index = 0, 3 do
		tilted(part, "Teeth", Vector3.new(1.06, 0.18, 0.2), CFrame.new(position) * CFrame.Angles(0, math.rad(45 * index), 0), SILVER_COLOR, METAL)
	end
	local glow = Instance.new("PointLight")
	glow.Range = 6
	glow.Brightness = 0.8
	glow.Color = rgb(200, 220, 255)
	glow.Parent = part
	addPrompt(part, "Take", "Silver gear")
	return part
end

-- Gyertya: a láng és a fénye addig nem látszik, amíg meg nem gyújtják (lásd setCandle).
function MapBuilder.candle(parent: Instance, position: Vector3): Part
	local part = hull(parent, "Candle", Vector3.new(0.5, 1.2, 0.5), position + Vector3.new(0, 0.6, 0))
	part.CanCollide = false
	part.CanQuery = false
	rod(part, "Plate", "y", 0.1, 1.3, position + Vector3.new(0, 0.05, 0), GOLD_COLOR, METAL)
	rod(part, "Holder", "y", 0.3, 0.6, position + Vector3.new(0, 0.2, 0), GOLD_COLOR, METAL)
	egg(part, "Ring", Vector3.new(0.4, 0.35, 0.12), position + Vector3.new(0.7, 0.2, 0), GOLD_COLOR, METAL)
	rod(part, "Wax", "y", 0.95, 0.42, position + Vector3.new(0, 0.72, 0), CREAM_COLOR)
	egg(part, "Drip", Vector3.new(0.16, 0.5, 0.16), position + Vector3.new(0.16, 0.95, -0.14), CREAM_COLOR)
	rod(part, "Wick", "y", 0.16, 0.05, position + Vector3.new(0, 1.26, 0), INK_COLOR)
	local flame = egg(part, "Flame", Vector3.new(0.24, 0.56, 0.24), position + Vector3.new(0, 1.52, 0), rgb(255, 176, 80), NEON)
	local core = egg(part, "FlameCore", Vector3.new(0.26, 0.3, 0.26), position + Vector3.new(0, 1.44, 0), rgb(255, 236, 170), NEON)
	core.CastShadow = false
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Range = 18
	light.Brightness = 2.2
	light.Color = rgb(255, 180, 100)
	light.Parent = flame
	for _, child in part:GetChildren() do
		child.CastShadow = false
	end
	addPrompt(part, "Light", "Candle")
	MapBuilder.setCandle(part, false)
	return part
end

function MapBuilder.setCandle(candle: Part, lit: boolean)
	local flame = candle:FindFirstChild("Flame") :: Part
	local core = candle:FindFirstChild("FlameCore") :: Part
	flame.Transparency = if lit then 0 else 1
	core.Transparency = if lit then 0 else 1
	local light = flame:FindFirstChild("Light") :: PointLight
	light.Enabled = lit
end

-- Lebegő névcédula egy plüss fölött.
function MapBuilder.nameTag(plush: Part, text: string)
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.new(0, 130, 0, 30)
	tag.StudsOffset = Vector3.new(0, 2.8, 0)
	tag.MaxDistance = 40
	tag.Parent = plush
	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 1, 0)
	name.BackgroundColor3 = rgb(250, 245, 230)
	name.TextColor3 = rgb(50, 40, 40)
	name.Font = Enum.Font.IndieFlower
	name.TextSize = 22
	name.Text = text
	name.Parent = tag
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = name
end

-- Zenedoboz: domború fedél, fém pántok, kurbli. size = az alsó doboz mérete.
local function musicBoxShape(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, trim: Color3): Part
	local part = box(parent, name, size, position, color, METAL)
	local top = size.Y / 2
	rod(part, "Lid", "x", size.X, size.Z * 0.98, position + Vector3.new(0, top, 0), color:Lerp(WHITE_COLOR, 0.12), METAL)
	deco(part, "Band", Vector3.new(size.X + 0.08, 0.1, size.Z + 0.08), position + Vector3.new(0, top, 0), trim, METAL)
	deco(part, "Band", Vector3.new(size.X + 0.08, 0.1, size.Z + 0.08), position + Vector3.new(0, 0.05 - top, 0), trim, METAL)
	for _, side in { -1, 1 } do
		rod(part, "Strap", "x", 0.12, size.Z * 1.03, position + Vector3.new(side * size.X * 0.32, top, 0), trim, METAL)
		for _, depth in { -1, 1 } do
			egg(part, "Foot", Vector3.new(0.24, 0.2, 0.24), position + Vector3.new(side * size.X * 0.42, -top, depth * size.Z * 0.4), trim, METAL)
			egg(part, "Heart", Vector3.new(0.2, 0.2, 0.08), position + Vector3.new(side * 0.07, 0.03, depth * (size.Z / 2 + 0.02)), trim, METAL)
		end
	end
	local handle = position + Vector3.new(size.X / 2 + 0.18, 0, 0)
	rod(part, "Crank", "x", 0.36, 0.1, handle, trim, METAL)
	deco(part, "Crank", Vector3.new(0.1, 0.45, 0.1), handle + Vector3.new(0.16, 0.18, 0), trim, METAL)
	egg(part, "CrankKnob", Vector3.new(0.2, 0.2, 0.2), handle + Vector3.new(0.22, 0.42, 0), trim, METAL)
	return part
end

-------------------------------------------------------------------------------
-- Bútorok
-------------------------------------------------------------------------------

-- Asztal: láthatatlan ütköződoboz, lap és négy esztergált láb.
local function tableShape(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3): Part
	local part = hull(parent, name, size, position)
	local top = size.Y / 2
	deco(part, "Top", Vector3.new(size.X, 0.25, size.Z), position + Vector3.new(0, top - 0.125, 0), color, WOOD)
	deco(part, "Apron", Vector3.new(size.X - 0.6, 0.45, size.Z - 0.6), position + Vector3.new(0, top - 0.45, 0), color:Lerp(INK_COLOR, 0.15), WOOD)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local foot = position + Vector3.new(x * (size.X / 2 - 0.45), 0, z * (size.Z / 2 - 0.45))
			rod(part, "Leg", "y", size.Y - 0.2, 0.34, foot - Vector3.new(0, 0.1, 0), color, WOOD)
			egg(part, "LegKnob", Vector3.new(0.52, 0.45, 0.52), foot + Vector3.new(0, top - 0.95, 0), color)
			egg(part, "LegFoot", Vector3.new(0.46, 0.3, 0.46), foot - Vector3.new(0, top - 0.15, 0), color)
		end
	end
	return part
end

local function chair(parent: Instance, x: number, z: number, back: number)
	local seat = hull(parent, "ChairSeat", Vector3.new(2, 2, 2), Vector3.new(x, 1, z))
	hull(parent, "ChairBack", Vector3.new(2, 2.5, 0.4), Vector3.new(x, 3.25, z + back * 0.8))
	rod(seat, "Cushion", "y", 0.3, 1.9, Vector3.new(x, 2, z), PINK_COLOR, FABRIC)
	deco(seat, "Seat", Vector3.new(2, 0.25, 2), Vector3.new(x, 1.75, z), WOOD_COLOR, WOOD)
	for _, side in { -1, 1 } do
		rod(seat, "Leg", "y", 1.7, 0.22, Vector3.new(x + side * 0.8, 0.85, z - back * 0.8), WOOD_COLOR, WOOD)
		rod(seat, "Leg", "y", 4.3, 0.24, Vector3.new(x + side * 0.8, 2.15, z + back * 0.8), WOOD_COLOR, WOOD)
		egg(seat, "Finial", Vector3.new(0.34, 0.34, 0.34), Vector3.new(x + side * 0.8, 4.4, z + back * 0.8), WOOD_COLOR)
		egg(seat, "BackHeart", Vector3.new(0.75, 0.75, 0.2), Vector3.new(x + side * 0.25, 3.5, z + back * 0.8), PINK_COLOR)
	end
	for _, y in { 2.7, 4.1 } do
		rod(seat, "BackRail", "x", 1.6, 0.2, Vector3.new(x, y, z + back * 0.8), WOOD_COLOR, WOOD)
	end
end

local BOOK_COLORS = { PINK_COLOR, MINT_COLOR, LILAC_COLOR, CREAM_COLOR, DEEP_PINK_COLOR, rgb(120, 150, 190), rgb(236, 206, 140) }

-- Könyvespolc egyenként kirakott könyvekkel. front: 1 = dél felé nyitott, -1 = észak felé
local function bookshelf(parent: Instance, name: string, width: number, depth: number, position: Vector3, front: number): Part
	local part = hull(parent, name, Vector3.new(width, 8, depth), position)
	local dark = DARK_WOOD_COLOR
	deco(part, "Back", Vector3.new(width, 7.8, 0.2), position - Vector3.new(0, 0.1, front * (depth / 2 - 0.1)), dark:Lerp(INK_COLOR, 0.35), WOOD)
	deco(part, "Cornice", Vector3.new(width + 0.4, 0.3, depth + 0.3), position + Vector3.new(0, 3.9, 0), dark, WOOD)
	deco(part, "Plinth", Vector3.new(width, 0.5, depth), position - Vector3.new(0, 3.75, 0), dark, WOOD)
	for _, side in { -1, 1 } do
		deco(part, "Side", Vector3.new(0.3, 7.6, depth), position + Vector3.new(side * (width / 2 - 0.15), -0.1, 0), dark, WOOD)
	end
	for row = 0, 3 do
		local y = position.Y - 3.5 + row * 1.82
		deco(part, "Board", Vector3.new(width - 0.4, 0.16, depth - 0.1), Vector3.new(position.X, y, position.Z), dark, WOOD)
		-- A számokból kevert méretek és színek mindig ugyanazt a polcot adják.
		local x = -width / 2 + 0.4
		local index = row * 5
		while x < width / 2 - 0.75 do
			index += 1
			local thickness = 0.22 + (index * 7 % 5) * 0.05
			if index % 9 == 4 then
				egg(part, "Trinket", Vector3.new(0.6, 0.7, 0.6), Vector3.new(position.X + x + 0.4, y + 0.42, position.Z + front * 0.15), if row % 2 == 0 then GOLD_COLOR else WHITE_COLOR)
				x += 0.9
			else
				local height = 1 + (index * 3 % 4) * 0.13
				deco(part, "Book", Vector3.new(thickness, height, depth * 0.6), Vector3.new(position.X + x + thickness / 2, y + 0.08 + height / 2, position.Z + front * 0.1), BOOK_COLORS[(index * 3 + row) % #BOOK_COLORS + 1])
				x += thickness + 0.03
			end
		end
	end
	return part
end

-- Cserepes növény (csak dísz)
local function plant(parent: Instance, x: number, y: number, z: number, scale: number, flower: Color3?)
	local base = Vector3.new(x, y, z)
	rod(parent, "Pot", "y", 1 * scale, 1.1 * scale, base + Vector3.new(0, 0.5 * scale, 0), rgb(206, 128, 104))
	rod(parent, "PotRim", "y", 0.22 * scale, 1.3 * scale, base + Vector3.new(0, 1 * scale, 0), rgb(220, 144, 118))
	for index = 0, 6 do
		local angle = math.rad(index * 51)
		local lean = if index % 2 == 0 then 28 else 50
		local frame = CFrame.new(base + Vector3.new(0, 1.05 * scale, 0)) * CFrame.Angles(0, angle, 0) * CFrame.Angles(math.rad(lean), 0, 0) * CFrame.new(0, 0.8 * scale, 0)
		local leaf = egg(parent, "Leaf", Vector3.new(0.5, 1.7, 0.16) * scale, base, LEAF_COLOR:Lerp(MINT_COLOR, (index % 3) * 0.2))
		leaf.CFrame = frame
		if flower and index % 2 == 0 then
			egg(parent, "Flower", Vector3.new(0.42, 0.42, 0.42) * scale, (frame * CFrame.new(0, 0.85 * scale, 0)).Position, flower)
		end
	end
end

-- Szegélyes szőnyeg
local function rug(parent: Instance, width: number, depth: number, x: number, z: number, border: Color3, inner: Color3)
	deco(parent, "Rug", Vector3.new(width, 0.08, depth), Vector3.new(x, 0.06, z), border, FABRIC)
	deco(parent, "RugLine", Vector3.new(width - 0.8, 0.08, depth - 0.8), Vector3.new(x, 0.09, z), CREAM_COLOR, FABRIC)
	deco(parent, "RugInner", Vector3.new(width - 1.2, 0.08, depth - 1.2), Vector3.new(x, 0.12, z), inner, FABRIC)
end

local function roundRug(parent: Instance, diameter: number, x: number, z: number, border: Color3, inner: Color3)
	rod(parent, "Rug", "y", 0.08, diameter, Vector3.new(x, 0.06, z), border, FABRIC)
	rod(parent, "RugLine", "y", 0.08, diameter - 1, Vector3.new(x, 0.09, z), CREAM_COLOR, FABRIC)
	rod(parent, "RugInner", "y", 0.08, diameter - 1.6, Vector3.new(x, 0.12, z), inner, FABRIC)
	rod(parent, "RugCenter", "y", 0.08, diameter * 0.35, Vector3.new(x, 0.15, z), border, FABRIC)
end

-- Kazettás ajtó díszei. front: a két oldalára is kerül.
local function dressDoor(door: Part, knob: Color3)
	local center = door.Position
	local shade = door.Color:Lerp(INK_COLOR, 0.3)
	local lightWood = door.Color:Lerp(WOOD_COLOR, 0.5)
	for _, side in { -1, 1 } do
		for _, x in { -1.9, 1.9 } do
			for _, row in { { 1.6, 3.4 }, { -2, 2.8 } } do
				deco(door, "Panel", Vector3.new(3, row[2], 0.1), center + Vector3.new(x, row[1], side * 0.52), shade, WOOD)
				deco(door, "PanelInner", Vector3.new(2.5, row[2] - 0.5, 0.1), center + Vector3.new(x, row[1], side * 0.56), lightWood, WOOD)
			end
		end
		deco(door, "KnobPlate", Vector3.new(0.4, 1.1, 0.1), center + Vector3.new(3.55, -0.2, side * 0.55), knob, METAL)
		egg(door, "Knob", Vector3.new(0.45, 0.45, 0.45), center + Vector3.new(3.55, -0.1, side * 0.8), knob, METAL)
	end
end

-- Arany hangjegy a falon
local function noteOnWall(parent: Instance, x: number, y: number, z: number)
	local head = egg(parent, "WallNote", Vector3.new(0.6, 0.42, 0.12), Vector3.new(x, y, z), GOLD_COLOR, METAL)
	head.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(20))
	deco(parent, "WallNote", Vector3.new(0.09, 1.5, 0.1), Vector3.new(x + 0.25, y + 0.8, z), GOLD_COLOR, METAL)
	tilted(parent, "WallNote", Vector3.new(0.6, 0.18, 0.1), CFrame.new(x + 0.5, y + 1.4, z) * CFrame.Angles(0, 0, math.rad(-32)), GOLD_COLOR, METAL)
end

-------------------------------------------------------------------------------
-- Kert és tető: a befejezéseknél innen látszik a ház.
-------------------------------------------------------------------------------

local function buildGarden(parent: Instance)
	local roofColor = rgb(92, 66, 92)
	for _, side in { -1, 1 } do
		local slope = Shapes.wedge(parent, "Roof", Vector3.new(84, 13, 33), CFrame.new(0, WALL_HEIGHT + 7.5, side * 16.5) * CFrame.Angles(0, if side == 1 then math.rad(180) else 0, 0), roofColor, Enum.Material.Slate)
		slope.CastShadow = false
	end
	deco(parent, "Eaves", Vector3.new(85, 0.7, 68), Vector3.new(0, WALL_HEIGHT + 1.2, 0), TRIM_COLOR)
	box(parent, "Chimney", Vector3.new(4, 12, 4), Vector3.new(-14, 22, 8), rgb(150, 96, 88), Enum.Material.Brick)

	-- Padlásablak a bejárat fölött
	rod(parent, "AtticWindow", "z", 0.4, 4.4, Vector3.new(0, 14.4, 33.6), TRIM_COLOR)
	deco(parent, "AtticDormer", Vector3.new(6, 5.4, 9), Vector3.new(0, 14.2, 29), rgb(196, 176, 184))
	for _, side in { -1, 1 } do
		tilted(parent, "AtticRoof", Vector3.new(5, 0.5, 10), CFrame.new(side * 1.9, 17.7, 29.2) * CFrame.Angles(0, 0, math.rad(side * -35)), roofColor)
	end
	rod(parent, "AtticGlass", "z", 0.42, 3.6, Vector3.new(0, 14.4, 33.65), rgb(255, 206, 140), NEON)
	deco(parent, "AtticBar", Vector3.new(0.2, 3.6, 0.5), Vector3.new(0, 14.4, 33.7), TRIM_COLOR)
	deco(parent, "AtticBar", Vector3.new(3.6, 0.2, 0.5), Vector3.new(0, 14.4, 33.7), TRIM_COLOR)

	-- Kerti út, tornác
	box(parent, "Porch", Vector3.new(12, 0.4, 5), Vector3.new(0, -0.7, 33), CREAM_COLOR, Enum.Material.Wood)
	for index = 0, 9 do
		rod(parent, "PathStone", "y", 0.12, 3.6 - index % 2 * 0.5, Vector3.new(if index % 2 == 0 then -0.6 else 0.7, -0.95, 38 + index * 3.6), rgb(150, 145, 155), Enum.Material.Slate)
	end
	for _, side in { -1, 1 } do
		rod(parent, "PorchPost", "y", 10, 0.5, Vector3.new(side * 5.5, 4.5, 35), TRIM_COLOR)
		egg(parent, "PorchLamp", Vector3.new(0.7, 0.9, 0.7), Vector3.new(side * 4.9, 6.4, 31.2), LAMP_COLOR, NEON)
	end
	deco(parent, "PorchRoof", Vector3.new(13, 0.5, 6), Vector3.new(0, 9.6, 33), roofColor)

	-- Bokrok a fal mentén, fák és kerítés körben
	for index, spot in { { -36, 33 }, { -32, 33.4 }, { -18, 33 }, { -13, 33.4 }, { -9, 32.6 }, { 9, 32.6 }, { 13, 33.4 }, { 18, 33 }, { 34, 33.4 }, { 38, 33 }, { -19, 38 }, { -33, 38 } } do
		local size = 3.6 + index % 3 * 0.7
		local bush = LEAF_COLOR:Lerp(rgb(40, 70, 60), 0.4 + index % 2 * 0.2)
		egg(parent, "Bush", Vector3.new(size * 1.3, size, size), Vector3.new(spot[1], size * 0.3 - 1, spot[2]), bush)
		for flower = 0, 3 do
			egg(parent, "BushFlower", Vector3.new(0.5, 0.5, 0.5), Vector3.new(spot[1] - 1.5 + flower, size * 0.62 - 0.9 + flower % 2 * 0.3, spot[2] + size * 0.36), if index % 2 == 0 then PINK_COLOR else CREAM_COLOR)
		end
	end
	for index, spot in { { -24, 58 }, { 22, 56 }, { -46, 48 }, { 46, 50 }, { 52, 10 }, { -54, 6 }, { -50, -36 }, { 48, -38 }, { 10, -46 }, { -18, -48 } } do
		local height = 9 + index % 3 * 2
		local crown = rgb(46, 78, 66):Lerp(rgb(80, 60, 92), index % 3 * 0.3)
		rod(parent, "Trunk", "y", height, 1.6, Vector3.new(spot[1], height / 2 - 1, spot[2]), rgb(80, 56, 50), WOOD)
		egg(parent, "Crown", Vector3.new(10, 8, 10), Vector3.new(spot[1], height + 1, spot[2]), crown)
		egg(parent, "Crown", Vector3.new(7, 6, 7), Vector3.new(spot[1] + 2.5, height + 4, spot[2] - 1), crown:Lerp(LEAF_COLOR, 0.25))
		egg(parent, "Crown", Vector3.new(6, 5, 6), Vector3.new(spot[1] - 3, height + 3, spot[2] + 1), crown:Lerp(LEAF_COLOR, 0.12))
	end
	for x = -60, 60, 4 do
		if math.abs(x) > 3 then
			deco(parent, "FencePost", Vector3.new(0.9, 3.6, 0.3), Vector3.new(x, 0.8, 70), TRIM_COLOR)
			deco(parent, "FencePost", Vector3.new(0.9, 3.6, 0.3), Vector3.new(x + 2, 0.8, 70), TRIM_COLOR)
		end
	end
	for _, side in { -1, 1 } do
		for _, y in { 0.2, 1.7 } do
			deco(parent, "FenceRail", Vector3.new(58, 0.35, 0.25), Vector3.new(side * 33, y, 70.2), TRIM_COLOR)
		end
	end
end

-------------------------------------------------------------------------------
-- A teljes pálya
-------------------------------------------------------------------------------

function MapBuilder.build(): Map
	local folder = Instance.new("Folder")
	folder.Name = "Map"

	local structure = Instance.new("Folder")
	structure.Name = "Structure"
	structure.Parent = folder

	-- Talaj, padló, plafon
	box(structure, "Ground", Vector3.new(400, 1, 400), Vector3.new(0, -1.5, 0), rgb(44, 66, 50), Enum.Material.Grass)
	box(structure, "Floor", Vector3.new(80, 1, 60), Vector3.new(0, -0.5, 0), FLOOR_COLOR, Enum.Material.WoodPlanks)
	box(structure, "Ceiling", Vector3.new(80, 1, 60), Vector3.new(0, WALL_HEIGHT + 0.5, 0), CEILING_COLOR)

	-- Külső falak (a déli falon a bejárati ajtó helye kimarad)
	wall(structure, -40, -30, -12, -30, nil, "bedroom")
	wall(structure, -12, -30, 12, -30, nil, "storage")
	wall(structure, 12, -30, 40, -30, nil, "music")
	wall(structure, -40, -30, -40, -5, nil, "bedroom")
	wall(structure, -40, -5, -40, 5, nil, "hall")
	wall(structure, -40, 5, -40, 30, nil, "living")
	wall(structure, 40, -30, 40, -5, "music", nil)
	wall(structure, 40, -5, 40, 5, "hall", nil)
	wall(structure, 40, 5, 40, 30, "kitchen", nil)
	wall(structure, -40, 30, -29, 30, "living", nil) -- itt nyílik a titkos fülke (2. fejezet)
	wall(structure, -23, 30, -12, 30, "living", nil)
	wall(structure, -12, 30, -4, 30, "hall", nil)
	wall(structure, 4, 30, 12, 30, "hall", nil)
	wall(structure, 12, 30, 40, 30, "kitchen", nil)

	-- A folyosó északi fala (ajtónyílások: hálószoba, raktár, zeneszoba)
	wall(structure, -40, -5, -30, -5, "bedroom", "hall")
	wall(structure, -22, -5, -12, -5, "bedroom", "hall")
	wall(structure, -12, -5, -4, -5, "storage", "hall")
	wall(structure, 4, -5, 12, -5, "storage", "hall")
	wall(structure, 12, -5, 22, -5, "music", "hall")
	wall(structure, 30, -5, 40, -5, "music", "hall")

	-- A folyosó déli fala (ajtónyílások: nappali, előszoba, konyha)
	wall(structure, -40, 5, -30, 5, "hall", "living")
	wall(structure, -22, 5, -12, 5, "hall", "living")
	wall(structure, -12, 5, -7, 5, "hall", "hall")
	wall(structure, 7, 5, 12, 5, "hall", "hall")
	wall(structure, 12, 5, 22, 5, "hall", "kitchen")
	wall(structure, 30, 5, 40, 5, "hall", "kitchen")

	-- Szobák közti válaszfalak
	wall(structure, -12, -30, -12, -5, "bedroom", "storage")
	wall(structure, 12, -30, 12, -5, "storage", "music")
	wall(structure, -12, 5, -12, 30, "living", "hall")
	wall(structure, 12, 5, 12, 30, "hall", "kitchen")

	doorway(structure, -26, -5, 8, "bedroom", "hall")
	doorway(structure, 0, -5, 8, "storage", "hall")
	doorway(structure, 26, -5, 8, "music", "hall")
	doorway(structure, -26, 5, 8, "hall", "living")
	doorway(structure, 0, 5, 14, "hall", "hall")
	doorway(structure, 26, 5, 8, "hall", "kitchen")
	doorway(structure, 0, 30, 8, "hall", nil)

	-- Mennyezeti lámpák: szobánként egy, a folyosón kettő.
	-- A sorrend számít: a történet a 3. (konyhai) lámpát villogtatja meg először.
	local lamps = {
		ceilingLamp(structure, 0, 17),
		ceilingLamp(structure, -26, 17),
		ceilingLamp(structure, 26, 17),
		ceilingLamp(structure, -22, -14), -- a baldachinos ágy mellett
		ceilingLamp(structure, 0, -17),
		ceilingLamp(structure, 26, -17),
		ceilingLamp(structure, -20, 0),
		ceilingLamp(structure, 20, 0),
	}

	buildGarden(structure)

	-- Kezdőpont az előszobában
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = Vector3.new(0, -0.4, 22)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = folder

	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = folder

	---------------------------------------------------------------------------
	-- Előszoba
	---------------------------------------------------------------------------

	rug(props, 5.4, 3.2, 0, 27, DEEP_PINK_COLOR, PINK_COLOR)
	roundRug(props, 9, 0, 17, PINK_COLOR, SOFT_PINK_COLOR)
	local shoes = hull(props, "ShoeCabinet", Vector3.new(5, 2, 1.5), Vector3.new(-8.5, 1, 28.5))
	deco(shoes, "Body", Vector3.new(4.8, 1.6, 1.4), Vector3.new(-8.5, 1, 28.5), WOOD_COLOR, WOOD)
	deco(shoes, "Top", Vector3.new(5.1, 0.2, 1.7), Vector3.new(-8.5, 1.9, 28.5), DARK_WOOD_COLOR, WOOD)
	for index = -1, 1 do
		deco(shoes, "Drawer", Vector3.new(1.4, 1.2, 0.1), Vector3.new(-8.5 + index * 1.55, 1, 27.78), WOOD_COLOR:Lerp(CREAM_COLOR, 0.25), WOOD)
		egg(shoes, "Knob", Vector3.new(0.2, 0.2, 0.2), Vector3.new(-8.5 + index * 1.55, 1.2, 27.68), GOLD_COLOR, METAL)
	end
	plant(props, -10.1, 2, 28.5, 0.7, PINK_COLOR)
	local windows = { window(props, Vector3.new(-8, 6.5, 29.5), "z-", 3, 2.5) }
	picture(props, Vector3.new(-11.5, 6, 14), "x+", rgb(146, 170, 214))
	picture(props, Vector3.new(11.5, 6, 14), "x-", rgb(222, 150, 160))
	-- Fogas kabáttal és kalappal
	rod(props, "CoatRack", "y", 6.4, 0.22, Vector3.new(-10.6, 3.2, 21), DARK_WOOD_COLOR, WOOD)
	rod(props, "CoatRackFoot", "y", 0.25, 1.8, Vector3.new(-10.6, 0.12, 21), DARK_WOOD_COLOR, WOOD)
	egg(props, "Coat", Vector3.new(0.9, 3, 1.5), Vector3.new(-10.3, 4.1, 21.2), LILAC_COLOR)
	rod(props, "HatBrim", "y", 0.12, 1.6, Vector3.new(-10.6, 6.4, 21), CREAM_COLOR)
	egg(props, "Hat", Vector3.new(1, 0.9, 1), Vector3.new(-10.6, 6.6, 21), CREAM_COLOR)

	---------------------------------------------------------------------------
	-- Folyosó
	---------------------------------------------------------------------------

	rug(props, 64, 4.4, 0, 0, DEEP_PINK_COLOR, PINK_COLOR)
	for x = -28, 28, 8 do
		tilted(props, "RugDiamond", Vector3.new(1.5, 0.08, 1.5), CFrame.new(x, 0.15, 0) * CFrame.Angles(0, math.rad(45), 0), CREAM_COLOR, FABRIC)
	end
	picture(props, Vector3.new(-15, 6, -4.5), "z+", LILAC_COLOR)
	picture(props, Vector3.new(15, 6, -4.5), "z+", rgb(222, 150, 160))
	picture(props, Vector3.new(-16, 6, 4.5), "z-", rgb(150, 196, 176))
	picture(props, Vector3.new(16, 6, 4.5), "z-", rgb(146, 170, 214))
	plant(props, -10.5, 0, -3.6, 1.1, nil)
	plant(props, 10.5, 0, 3.6, 1.1, SOFT_PINK_COLOR)

	---------------------------------------------------------------------------
	-- Nappali
	---------------------------------------------------------------------------

	rug(props, 14, 12, -26, 18, DEEP_PINK_COLOR, SOFT_PINK_COLOR)
	local sofa = hull(props, "SofaSeat", Vector3.new(4, 1.5, 10), Vector3.new(-36.25, 0.75, 18))
	hull(props, "SofaBack", Vector3.new(1, 3.5, 10), Vector3.new(-38.75, 1.75, 18))
	deco(sofa, "Base", Vector3.new(4.6, 0.8, 11), Vector3.new(-36.6, 0.7, 18), DEEP_PINK_COLOR, FABRIC)
	deco(sofa, "Back", Vector3.new(1.1, 3.2, 10.4), Vector3.new(-38.7, 2, 18), DEEP_PINK_COLOR, FABRIC)
	rod(sofa, "BackRoll", "z", 10.6, 1.3, Vector3.new(-38.65, 3.6, 18), DEEP_PINK_COLOR, FABRIC)
	for index = -1, 1 do
		local z = 18 + index * 3.3
		deco(sofa, "SeatCushion", Vector3.new(3.4, 0.8, 3.2), Vector3.new(-36.4, 1.45, z), PINK_COLOR, FABRIC)
		rod(sofa, "SeatRoll", "z", 3.2, 0.8, Vector3.new(-34.7, 1.45, z), PINK_COLOR, FABRIC)
		egg(sofa, "BackCushion", Vector3.new(1.3, 2.2, 3.2), Vector3.new(-37.9, 2.8, z), PINK_COLOR)
	end
	for _, z in { 12.5, 23.5 } do
		hull(props, "SofaArm", Vector3.new(5, 2.5, 1), Vector3.new(-36.75, 1.25, z))
		deco(sofa, "Arm", Vector3.new(4.8, 1.8, 0.9), Vector3.new(-36.7, 1.2, z), DEEP_PINK_COLOR, FABRIC)
		rod(sofa, "ArmRoll", "x", 5, 1.2, Vector3.new(-36.7, 2.2, z), DEEP_PINK_COLOR, FABRIC)
		egg(sofa, "ArmButton", Vector3.new(0.14, 0.4, 0.4), Vector3.new(-34.18, 2.2, z), GOLD_COLOR)
		egg(sofa, "Foot", Vector3.new(0.5, 0.5, 0.5), Vector3.new(-34.8, 0.2, z), DARK_WOOD_COLOR)
	end
	for _, cushion in { { 14.4, CREAM_COLOR }, { 21.6, LILAC_COLOR } } do
		local pillow = egg(sofa, "Cushion", Vector3.new(0.8, 1.7, 1.7), Vector3.new(-36.8, 2.6, cushion[1]), cushion[2])
		pillow.CFrame = CFrame.new(-36.8, 2.6, cushion[1]) * CFrame.Angles(0, 0, math.rad(18))
	end
	local coffeeTable = tableShape(props, "CoffeeTable", Vector3.new(6, 2, 4), Vector3.new(-26, 1, 18), WOOD_COLOR)
	deco(coffeeTable, "Magazine", Vector3.new(1.1, 0.08, 1.5), Vector3.new(-24.2, 2.04, 17.4), MINT_COLOR)
	deco(coffeeTable, "Magazine", Vector3.new(1.1, 0.08, 1.5), Vector3.new(-24, 2.1, 17.6), PINK_COLOR)
	table.insert(windows, window(props, Vector3.new(-39.5, 6.8, 18), "x+", 6, 3))
	bookshelf(props, "Bookshelf", 8, 1.5, Vector3.new(-17, 4, 6.5), 1)

	rod(props, "FloorLampFoot", "y", 0.2, 1.6, Vector3.new(-37, 0.1, 8), GOLD_COLOR, METAL)
	rod(props, "FloorLampPole", "y", 6, 0.18, Vector3.new(-37, 3, 8), GOLD_COLOR, METAL)
	local floorLamp = rod(props, "FloorLamp", "y", 1.3, 1.9, Vector3.new(-37, 6.5, 8), LAMP_COLOR, NEON)
	rod(props, "FloorLampTrim", "y", 0.14, 2.05, Vector3.new(-37, 5.86, 8), DEEP_PINK_COLOR)
	rod(props, "FloorLampTrim", "y", 0.14, 1.95, Vector3.new(-37, 7.18, 8), DEEP_PINK_COLOR)
	table.insert(lamps, addLight(floorLamp, 12, 0.4))

	-- Kandalló a keleti falnál
	local hearth = hull(props, "Fireplace", Vector3.new(2, 5.4, 6.4), Vector3.new(-13.5, 2.7, 14))
	local brick = rgb(176, 112, 104)
	for _, side in { -1, 1 } do
		deco(hearth, "Pillar", Vector3.new(1.8, 4.4, 1.5), Vector3.new(-13.5, 2.2, 14 + side * 2.3), brick, Enum.Material.Brick)
	end
	deco(hearth, "Top", Vector3.new(1.8, 1.4, 6.1), Vector3.new(-13.5, 4.3, 14), brick, Enum.Material.Brick)
	deco(hearth, "Mantel", Vector3.new(2.5, 0.35, 7), Vector3.new(-13.6, 5.15, 14), TRIM_COLOR)
	deco(hearth, "Inside", Vector3.new(0.4, 3.6, 3.2), Vector3.new(-12.8, 1.8, 14), INK_COLOR)
	deco(hearth, "Slab", Vector3.new(3, 0.2, 6.4), Vector3.new(-14, 0.1, 14), STONE_COLOR, Enum.Material.Slate)
	for index = -1, 1 do
		rod(hearth, "Log", "z", 2.4, 0.45, Vector3.new(-13.5 + math.abs(index) * 0.3, 0.45 + (1 - math.abs(index)) * 0.35, 14 + index * 0.15), DARK_WOOD_COLOR, WOOD)
	end
	local ember = egg(hearth, "Ember", Vector3.new(0.7, 1.1, 1.3), Vector3.new(-13.6, 1.05, 14), rgb(255, 150, 70), NEON)
	table.insert(lamps, addLight(ember, 12, 0.35))
	egg(hearth, "MantelVase", Vector3.new(0.7, 1, 0.7), Vector3.new(-13.6, 5.8, 11.8), LILAC_COLOR)
	rod(hearth, "MantelClock", "x", 0.5, 1.3, Vector3.new(-13.6, 6, 14), GOLD_COLOR, METAL)
	rod(hearth, "ClockFace", "x", 0.55, 1.05, Vector3.new(-13.62, 6, 14), CREAM_COLOR)
	deco(hearth, "ClockHand", Vector3.new(0.6, 0.42, 0.07), Vector3.new(-13.63, 6.15, 14), INK_COLOR)
	deco(hearth, "ClockHand", Vector3.new(0.6, 0.07, 0.3), Vector3.new(-13.63, 6, 14.12), INK_COLOR)
	plant(props, -31.5, 0, 28, 1.3, nil)

	---------------------------------------------------------------------------
	-- Konyha
	---------------------------------------------------------------------------

	deco(props, "KitchenTiles", Vector3.new(27, 0.06, 24), Vector3.new(26, 0.03, 17.5), CREAM_COLOR)
	for column = 0, 8 do
		for row = 0, 7 do
			if (column + row) % 2 == 0 then
				deco(props, "Tile", Vector3.new(2.95, 0.06, 2.95), Vector3.new(14 + column * 3, 0.06, 7 + row * 3), rgb(176, 206, 192))
			end
		end
	end
	local counter = hull(props, "KitchenCounter", Vector3.new(3, 3, 20), Vector3.new(37.5, 1.5, 17))
	hull(props, "Countertop", Vector3.new(3.4, 0.3, 20.4), Vector3.new(37.5, 3.15, 17))
	deco(counter, "Body", Vector3.new(2.8, 2.5, 20), Vector3.new(37.6, 1.75, 17), CREAM_COLOR)
	deco(counter, "Kick", Vector3.new(2.5, 0.5, 20), Vector3.new(37.7, 0.25, 17), DARK_WOOD_COLOR)
	deco(counter, "Top", Vector3.new(3.4, 0.3, 20.4), Vector3.new(37.5, 3.15, 17), WOOD_COLOR, WOOD)
	deco(props, "UpperCabinets", Vector3.new(1.6, 2.5, 20), Vector3.new(38.7, 7.5, 17), CREAM_COLOR)
	deco(props, "Backsplash", Vector3.new(0.1, 2.8, 20), Vector3.new(39.35, 4.7, 17), rgb(236, 196, 204))
	for index = 0, 7 do
		local z = 8.25 + index * 2.5
		local oven = index == 6
		if not oven then
			deco(counter, "Door", Vector3.new(0.12, 2.1, 2.2), Vector3.new(36.16, 1.75, z), rgb(200, 222, 210))
			egg(counter, "Knob", Vector3.new(0.22, 0.22, 0.22), Vector3.new(36.02, 2.45, z + 0.7), GOLD_COLOR, METAL)
		end
		deco(props, "UpperDoor", Vector3.new(0.12, 2.2, 2.2), Vector3.new(37.86, 7.5, z), rgb(200, 222, 210))
		egg(props, "Knob", Vector3.new(0.22, 0.22, 0.22), Vector3.new(37.74, 6.75, z + 0.7), GOLD_COLOR, METAL)
	end
	-- Sütő és főzőlap
	deco(counter, "Oven", Vector3.new(0.14, 2.3, 2.3), Vector3.new(36.15, 1.7, 23.25), SILVER_COLOR, METAL)
	deco(counter, "OvenGlass", Vector3.new(0.16, 1.1, 1.7), Vector3.new(36.13, 1.5, 23.25), INK_COLOR)
	rod(counter, "OvenHandle", "z", 1.8, 0.14, Vector3.new(35.95, 2.35, 23.25), SILVER_COLOR, METAL)
	deco(counter, "Hob", Vector3.new(2.4, 0.08, 2.4), Vector3.new(37.5, 3.33, 23.25), INK_COLOR)
	for _, x in { -0.6, 0.6 } do
		rod(counter, "Burner", "y", 0.08, 0.9, Vector3.new(37.5 + x, 3.38, 23.25 + x * 0.8), STONE_COLOR)
	end
	egg(counter, "Kettle", Vector3.new(1.1, 0.95, 1.1), Vector3.new(38.1, 3.85, 23.75), PINK_COLOR)
	rod(counter, "KettleLid", "y", 0.15, 0.5, Vector3.new(38.1, 4.3, 23.75), DEEP_PINK_COLOR)
	egg(counter, "KettleKnob", Vector3.new(0.18, 0.18, 0.18), Vector3.new(38.1, 4.44, 23.75), GOLD_COLOR)
	tilted(counter, "KettleSpout", Vector3.new(0.6, 0.18, 0.18), CFrame.new(37.5, 4, 23.75) * CFrame.Angles(0, 0, math.rad(-35)), PINK_COLOR)
	-- Mosogató
	deco(counter, "Sink", Vector3.new(1.9, 0.08, 2.8), Vector3.new(37.4, 3.32, 17), SILVER_COLOR, METAL)
	deco(counter, "SinkBowl", Vector3.new(1.5, 0.08, 2.4), Vector3.new(37.4, 3.35, 17), rgb(120, 126, 138), METAL)
	rod(counter, "Tap", "y", 1.1, 0.16, Vector3.new(38.6, 3.8, 17), SILVER_COLOR, METAL)
	rod(counter, "Tap", "x", 0.9, 0.16, Vector3.new(38.2, 4.35, 17), SILVER_COLOR, METAL)
	-- Befőttesüvegek és kenyér
	for index = 0, 2 do
		rod(counter, "Jar", "y", 0.9 - index * 0.12, 0.6, Vector3.new(38.5, 3.7, 13.6 + index * 0.75), BOOK_COLORS[index + 1])
		rod(counter, "JarLid", "y", 0.14, 0.66, Vector3.new(38.5, 4.2 - index * 0.06, 13.6 + index * 0.75), WOOD_COLOR)
	end
	egg(counter, "Bread", Vector3.new(0.9, 0.7, 1.7), Vector3.new(37.4, 3.65, 20.3), rgb(214, 154, 96))

	local fridge = hull(props, "Fridge", Vector3.new(3, 7, 2.4), Vector3.new(37.5, 3.5, 28.25))
	deco(fridge, "Body", Vector3.new(2.9, 6.8, 2.4), Vector3.new(37.55, 3.6, 28.25), MINT_COLOR)
	deco(fridge, "Freezer", Vector3.new(0.14, 2, 2.2), Vector3.new(36.06, 5.8, 28.25), MINT_COLOR:Lerp(WHITE_COLOR, 0.3))
	deco(fridge, "Door", Vector3.new(0.14, 4.3, 2.2), Vector3.new(36.06, 2.5, 28.25), MINT_COLOR:Lerp(WHITE_COLOR, 0.3))
	for _, y in { 3.8, 5.6 } do
		rod(fridge, "Handle", "y", 1.1, 0.16, Vector3.new(35.88, y, 27.4), SILVER_COLOR, METAL)
	end
	for index, spot in { { 3.6, 28.6 }, { 3, 28.1 }, { 5.9, 28.7 } } do
		egg(fridge, "Magnet", Vector3.new(0.1, 0.3, 0.3), Vector3.new(35.98, spot[1], spot[2]), BOOK_COLORS[index])
	end

	local kitchenTable = tableShape(props, "KitchenTable", Vector3.new(6, 3, 4), Vector3.new(24, 1.5, 18), WOOD_COLOR)
	addPrompt(kitchenTable, "Set the table", "Kitchen table")
	deco(kitchenTable, "Tablecloth", Vector3.new(6.2, 0.08, 2.6), Vector3.new(24, 3.03, 18), WHITE_COLOR, FABRIC)
	deco(kitchenTable, "Tablecloth", Vector3.new(6.24, 0.08, 1.9), Vector3.new(24, 3.045, 18), SOFT_PINK_COLOR, FABRIC)
	for _, side in { -1, 1 } do
		deco(kitchenTable, "ClothDrop", Vector3.new(0.08, 0.7, 2.6), Vector3.new(24 + side * 3.1, 2.7, 18), WHITE_COLOR, FABRIC)
		deco(kitchenTable, "ClothDrop", Vector3.new(0.1, 0.55, 1.9), Vector3.new(24 + side * 3.11, 2.77, 18), SOFT_PINK_COLOR, FABRIC)
	end
	chair(props, 24, 14.5, -1)
	chair(props, 24, 21.5, 1)
	table.insert(windows, window(props, Vector3.new(26, 6.5, 29.5), "z-", 6, 3))
	plant(props, 20, 0, 28, 1.2, PINK_COLOR)

	---------------------------------------------------------------------------
	-- Hálószoba
	---------------------------------------------------------------------------

	roundRug(props, 11, -26, -11.5, rgb(160, 136, 204), LILAC_COLOR)
	local bed = hull(props, "Bed", Vector3.new(8, 2, 12), Vector3.new(-30, 1, -22))
	hull(props, "Headboard", Vector3.new(8, 4.5, 0.6), Vector3.new(-30, 2.25, -28.9))
	deco(bed, "Frame", Vector3.new(8, 0.8, 12), Vector3.new(-30, 0.8, -22), TRIM_COLOR, WOOD)
	deco(bed, "Mattress", Vector3.new(7.6, 0.8, 11.6), Vector3.new(-30, 1.6, -22), WHITE_COLOR, FABRIC)
	deco(bed, "Blanket", Vector3.new(8.1, 0.7, 7.4), Vector3.new(-30, 1.85, -19.7), PINK_COLOR, FABRIC)
	rod(bed, "BlanketFold", "x", 8.1, 0.8, Vector3.new(-30, 2.1, -23.3), SOFT_PINK_COLOR, FABRIC)
	for index = 0, 3 do
		deco(bed, "BlanketStripe", Vector3.new(8.14, 0.72, 0.35), Vector3.new(-30, 1.86, -21.8 + index * 1.7), SOFT_PINK_COLOR, FABRIC)
	end
	deco(bed, "HeadboardPanel", Vector3.new(7.6, 3.8, 0.4), Vector3.new(-30, 2.8, -28.9), TRIM_COLOR, WOOD)
	rod(bed, "HeadboardArch", "z", 0.42, 5, Vector3.new(-30, 4.4, -28.9), TRIM_COLOR)
	for _, side in { -1, 1 } do
		egg(bed, "HeadHeart", Vector3.new(1, 1, 0.3), Vector3.new(-30 + side * 0.36, 5.2, -28.65), PINK_COLOR)
	end
	local heart = tilted(bed, "HeadHeart", Vector3.new(0.92, 0.92, 0.28), CFrame.new(-30, 4.95, -28.65) * CFrame.Angles(0, 0, math.rad(45)), PINK_COLOR)
	heart.CastShadow = false
	-- Baldachin: négy oszlop, tető és összefogott függönyök
	for _, x in { -1, 1 } do
		for _, z in { -28.4, -16.2 } do
			rod(bed, "Post", "y", 8.4, 0.3, Vector3.new(-30 + x * 3.9, 4.2, z), TRIM_COLOR)
			egg(bed, "PostKnob", Vector3.new(0.55, 0.55, 0.55), Vector3.new(-30 + x * 3.9, 8.6, z), GOLD_COLOR, METAL)
			for fold = 0, 2 do
				rod(bed, "Drape", "y", 6.6, 0.5, Vector3.new(-30 + x * 3.9, 5, z + (if z < -20 then 1 else -1) * (0.3 + fold * 0.4)), if fold % 2 == 0 then SOFT_PINK_COLOR else rgb(255, 224, 232), FABRIC)
			end
		end
		deco(bed, "CanopyRail", Vector3.new(0.3, 0.7, 12.4), Vector3.new(-30 + x * 3.9, 8.2, -22.3), PINK_COLOR, FABRIC)
	end
	for _, z in { -28.4, -16.2 } do
		deco(bed, "CanopyRail", Vector3.new(8, 0.7, 0.3), Vector3.new(-30, 8.2, z), PINK_COLOR, FABRIC)
	end
	local canopy = deco(bed, "Canopy", Vector3.new(7.8, 0.12, 12.2), Vector3.new(-30, 8.45, -22.3), SOFT_PINK_COLOR, FABRIC)
	canopy.CastShadow = false

	local nightstand = hull(props, "Nightstand", Vector3.new(3, 2, 3), Vector3.new(-37, 1, -27))
	deco(nightstand, "Body", Vector3.new(2.7, 1.6, 2.7), Vector3.new(-37, 1, -27), TRIM_COLOR, WOOD)
	deco(nightstand, "Top", Vector3.new(3, 0.2, 3), Vector3.new(-37, 1.9, -27), WOOD_COLOR, WOOD)
	deco(nightstand, "Drawer", Vector3.new(2.2, 1, 0.1), Vector3.new(-37, 1.05, -25.62), rgb(226, 210, 232))
	egg(nightstand, "Knob", Vector3.new(0.25, 0.25, 0.25), Vector3.new(-37, 1.05, -25.5), GOLD_COLOR, METAL)

	local pillow = hull(props, "Pillow", Vector3.new(5, 0.8, 2.5), Vector3.new(-30, 2.4, -26.5))
	for _, side in { -1, 1 } do
		egg(pillow, "Pillow", Vector3.new(3.3, 1.1, 2.3), Vector3.new(-30 + side * 1.5, 2.35, -26.6), WHITE_COLOR)
	end
	egg(pillow, "HeartPillow", Vector3.new(1.6, 1.4, 0.8), Vector3.new(-30, 2.8, -25.6), PINK_COLOR)
	addPrompt(pillow, "Look under", "Pillow")
	table.insert(windows, window(props, Vector3.new(-39.5, 6.5, -14), "x+", 6, 3))

	-- Fésülködőasztal tükörrel
	local dresser = hull(props, "Dresser", Vector3.new(5, 3, 2), Vector3.new(-19, 1.5, -28.4))
	deco(dresser, "Body", Vector3.new(4.8, 2.4, 1.8), Vector3.new(-19, 1.6, -28.4), TRIM_COLOR, WOOD)
	deco(dresser, "Top", Vector3.new(5.2, 0.2, 2.1), Vector3.new(-19, 2.9, -28.4), WOOD_COLOR, WOOD)
	for _, x in { -1.15, 1.15 } do
		for _, y in { 1.1, 2.1 } do
			deco(dresser, "Drawer", Vector3.new(2, 0.8, 0.1), Vector3.new(-19 + x, y, -27.46), rgb(226, 210, 232))
			egg(dresser, "Knob", Vector3.new(0.22, 0.22, 0.22), Vector3.new(-19 + x, y, -27.36), GOLD_COLOR, METAL)
		end
	end
	egg(dresser, "MirrorFrame", Vector3.new(3, 3.8, 0.24), Vector3.new(-19, 5.1, -29.2), GOLD_COLOR, METAL)
	egg(dresser, "Mirror", Vector3.new(2.6, 3.4, 0.3), Vector3.new(-19, 5.1, -29.17), rgb(186, 200, 226))
	egg(dresser, "Perfume", Vector3.new(0.45, 0.6, 0.45), Vector3.new(-20.6, 3.3, -28.3), LILAC_COLOR)
	egg(dresser, "Perfume", Vector3.new(0.4, 0.5, 0.4), Vector3.new(-20, 3.24, -28), PINK_COLOR)
	noteOnWall(props, -34.6, 6.4, -29.35)

	---------------------------------------------------------------------------
	-- Zeneszoba
	---------------------------------------------------------------------------

	roundRug(props, 13, 26, -20, rgb(132, 52, 78), rgb(168, 84, 106))
	local pedestal = hull(props, "Pedestal", Vector3.new(3, 3, 3), Vector3.new(26, 1.5, -22))
	rod(pedestal, "Base", "y", 0.4, 3.2, Vector3.new(26, 0.2, -22), TRIM_COLOR, Enum.Material.Marble)
	rod(pedestal, "Base", "y", 0.3, 2.6, Vector3.new(26, 0.55, -22), TRIM_COLOR, Enum.Material.Marble)
	rod(pedestal, "Column", "y", 2, 1.7, Vector3.new(26, 1.6, -22), TRIM_COLOR, Enum.Material.Marble)
	rod(pedestal, "Capital", "y", 0.25, 2.4, Vector3.new(26, 2.6, -22), GOLD_COLOR, METAL)
	rod(pedestal, "Top", "y", 0.3, 3.4, Vector3.new(26, 2.87, -22), TRIM_COLOR, Enum.Material.Marble)
	rod(pedestal, "Cloth", "y", 0.06, 2.9, Vector3.new(26, 3.03, -22), DEEP_PINK_COLOR, FABRIC)
	local musicBox = musicBoxShape(props, "MusicBox", Vector3.new(2, 1, 1.5), Vector3.new(26, 3.55, -22), SILVER_COLOR, GOLD_COLOR)
	addPrompt(musicBox, "Wind up", "Silver music box")
	-- Kis balerina a zenedoboz tetején
	rod(musicBox, "DancerLeg", "y", 0.5, 0.07, Vector3.new(26, 5, -22), WHITE_COLOR)
	egg(musicBox, "DancerSkirt", Vector3.new(0.7, 0.16, 0.7), Vector3.new(26, 5.25, -22), SOFT_PINK_COLOR)
	egg(musicBox, "DancerBody", Vector3.new(0.2, 0.42, 0.18), Vector3.new(26, 5.45, -22), PINK_COLOR)
	egg(musicBox, "DancerHead", Vector3.new(0.22, 0.24, 0.22), Vector3.new(26, 5.76, -22), rgb(255, 226, 210))
	rod(musicBox, "DancerArms", "x", 0.7, 0.05, Vector3.new(26, 5.58, -22), rgb(255, 226, 210))

	local black = rgb(46, 36, 42)
	local piano = hull(props, "Piano", Vector3.new(8, 5, 2), Vector3.new(34, 2.5, -28.4))
	deco(piano, "Body", Vector3.new(8, 4.8, 1.6), Vector3.new(34, 2.4, -28.6), black)
	deco(piano, "Lid", Vector3.new(8.3, 0.22, 2), Vector3.new(34, 4.9, -28.5), black)
	deco(piano, "KeyBed", Vector3.new(7.8, 0.4, 1.7), Vector3.new(34, 2.65, -27.1), black)
	deco(piano, "FrontPanel", Vector3.new(7, 1.2, 0.1), Vector3.new(34, 4, -27.76), black:Lerp(DEEP_PINK_COLOR, 0.25))
	deco(piano, "Keys", Vector3.new(7.2, 0.14, 1.1), Vector3.new(34, 2.92, -26.95), WHITE_COLOR)
	for index = 0, 20 do
		if index % 7 ~= 2 and index % 7 ~= 6 then
			deco(piano, "BlackKey", Vector3.new(0.2, 0.14, 0.65), Vector3.new(30.75 + index * 0.34, 3.02, -27.15), INK_COLOR)
		end
	end
	for _, side in { -1, 1 } do
		rod(piano, "PianoLeg", "y", 2.5, 0.35, Vector3.new(34 + side * 3.6, 1.25, -26.5), black)
		deco(piano, "Cheek", Vector3.new(0.3, 0.6, 1.6), Vector3.new(34 + side * 3.85, 2.95, -27.05), black)
		rod(piano, "PianoCandle", "y", 0.7, 0.22, Vector3.new(34 + side * 3, 5.35, -28.5), CREAM_COLOR)
	end
	tilted(piano, "Sheet", Vector3.new(1.7, 1.2, 0.05), CFrame.new(34, 3.75, -27.55) * CFrame.Angles(math.rad(-14), 0, 0), rgb(250, 245, 230))
	for index = 0, 3 do
		tilted(piano, "SheetLine", Vector3.new(1.4, 0.04, 0.06), CFrame.new(34, 3.75, -27.55) * CFrame.Angles(math.rad(-14), 0, 0) * CFrame.new(0, 0.4 - index * 0.25, 0.01), INK_COLOR)
	end
	local bench = hull(props, "PianoBench", Vector3.new(4, 1.5, 1.5), Vector3.new(34, 0.75, -24.5))
	deco(bench, "Seat", Vector3.new(4, 0.3, 1.5), Vector3.new(34, 1.35, -24.5), black)
	deco(bench, "SeatCushion", Vector3.new(3.6, 0.12, 1.2), Vector3.new(34, 1.46, -24.5), DEEP_PINK_COLOR, FABRIC)
	for _, x in { -1.7, 1.7 } do
		for _, z in { -0.5, 0.5 } do
			rod(bench, "Leg", "y", 1.2, 0.2, Vector3.new(34 + x, 0.6, -24.5 + z), black)
		end
	end
	table.insert(windows, window(props, Vector3.new(39.5, 6.5, -17), "x-", 6, 3))
	picture(props, Vector3.new(20, 6, -29.5), "z+", rgb(120, 132, 176))
	for index, height in { 6.2, 7.1, 6.6, 7.5 } do
		noteOnWall(props, 23 + index * 1.7, height, -29.35)
	end
	-- Kottatartó
	rod(props, "StandPole", "y", 3.8, 0.12, Vector3.new(18, 1.9, -25), GOLD_COLOR, METAL)
	rod(props, "StandFoot", "y", 0.12, 1.4, Vector3.new(18, 0.06, -25), GOLD_COLOR, METAL)
	tilted(props, "StandDesk", Vector3.new(1.8, 1.3, 0.1), CFrame.new(18, 4.1, -25) * CFrame.Angles(math.rad(-25), 0, 0), GOLD_COLOR, METAL)
	tilted(props, "StandSheet", Vector3.new(1.5, 1.1, 0.12), CFrame.new(18, 4.12, -24.96) * CFrame.Angles(math.rad(-25), 0, 0), rgb(250, 245, 230))

	local note = deco(props, "Note", Vector3.new(1.5, 0.1, 2), Vector3.new(21.5, 0.2, -18), rgb(240, 235, 210))
	note.Transparency = 1
	addPrompt(note, "Read", "Crumpled note")

	---------------------------------------------------------------------------
	-- Tárgyak, amiket össze kell szedni
	---------------------------------------------------------------------------

	local cups = {}
	for _, position in { Vector3.new(37, 3.8, 12), Vector3.new(-26, 2.5, 18), Vector3.new(-37, 2.5, -27) } do
		local teacup = cup(props, position)
		addPrompt(teacup, "Take", "Teacup")
		table.insert(cups, teacup)
	end

	local plushies = {}
	local plushieSpots = {
		{ Vector3.new(-37, 1, 27), rgb(255, 180, 200), -1 },
		{ Vector3.new(15, 1, 27), rgb(170, 200, 250), -1 },
		{ Vector3.new(-15, 1, -8), rgb(250, 226, 150), -1 },
		{ Vector3.new(38, 1, 0), rgb(180, 232, 186), 1 },
	}
	for _, spot in plushieSpots do
		local plush = plushie(props, spot[1], spot[2], spot[3])
		addPrompt(plush, "Pick up", "Plushie")
		table.insert(plushies, plush)
	end

	---------------------------------------------------------------------------
	-- Raktár: zárt ajtó, mögötte névcédulás plüssök és a bejárati kulcs.
	-- Szándékosan kopár és hideg, hogy elüssön a ház többi részétől.
	---------------------------------------------------------------------------

	local storageDoor = box(props, "StorageDoor", Vector3.new(8, DOOR_HEIGHT, 1), Vector3.new(0, DOOR_HEIGHT / 2, -5), DARK_WOOD_COLOR, WOOD)
	dressDoor(storageDoor, SILVER_COLOR)
	addPrompt(storageDoor, "Open", "Storage room")

	deco(props, "StorageFloor", Vector3.new(23, 0.06, 24), Vector3.new(0, 0.03, -17.5), STONE_COLOR, Enum.Material.Concrete)

	local pastel = {
		rgb(236, 160, 182),
		rgb(160, 190, 238),
		rgb(238, 216, 146),
		rgb(172, 222, 176),
		rgb(204, 172, 240),
	}
	local index = 0
	for _, x in { -10, -6.5, 6.5, 10 } do -- középen széles folyosó marad
		for z = -22, -10, 4 do
			index += 1
			local plush = plushie(props, Vector3.new(x, 1, z), pastel[index % #pastel + 1])
			paperTag(plush, 1)
		end
	end
	-- Pókháló a sarkokban
	for _, side in { -1, 1 } do
		for strand = 0, 3 do
			tilted(props, "Cobweb", Vector3.new(0.03, 0.03, 3.4 - strand * 0.6), CFrame.new(side * 10.6, 8.9 + strand * 0.2, -28.6) * CFrame.Angles(math.rad(20 + strand * 14), math.rad(side * 45), 0), rgb(190, 190, 200))
		end
	end

	local shelf = hull(props, "Shelf", Vector3.new(4, 1, 2), Vector3.new(0, 0.5, -27))
	deco(shelf, "Chest", Vector3.new(4, 0.9, 2), Vector3.new(0, 0.45, -27), DARK_WOOD_COLOR, WOOD)
	for _, x in { -1.5, 0, 1.5 } do
		deco(shelf, "Strap", Vector3.new(0.25, 0.98, 2.06), Vector3.new(x, 0.48, -27), SILVER_COLOR, METAL)
	end
	local frontDoorKey = hull(props, "FrontDoorKey", Vector3.new(0.4, 0.4, 1.2), Vector3.new(0, 1.3, -27))
	local keyColor = rgb(255, 215, 90)
	rod(frontDoorKey, "Bow", "y", 0.14, 0.6, Vector3.new(0, 1.12, -27.45), keyColor, NEON)
	rod(frontDoorKey, "BowHole", "y", 0.16, 0.26, Vector3.new(0, 1.12, -27.45), DARK_WOOD_COLOR)
	rod(frontDoorKey, "Shaft", "z", 0.95, 0.14, Vector3.new(0, 1.12, -26.8), keyColor, NEON)
	for _, z in { -26.45, -26.65 } do
		deco(frontDoorKey, "Bit", Vector3.new(0.3, 0.12, 0.1), Vector3.new(0.17, 1.12, z), keyColor, NEON)
	end
	addPrompt(frontDoorKey, "Take", "Front door key")

	---------------------------------------------------------------------------
	-- Bejárati ajtó és a kis zenedobozok
	---------------------------------------------------------------------------

	local frontDoor = box(props, "FrontDoor", Vector3.new(8, DOOR_HEIGHT, 1), Vector3.new(0, DOOR_HEIGHT / 2, 30), rgb(128, 70, 78), WOOD)
	dressDoor(frontDoor, GOLD_COLOR)
	addPrompt(frontDoor, "Open", "Front door")

	local calmBoxes = {}
	for _, position in { Vector3.new(-38, 0, 0), Vector3.new(10, 0, 28) } do
		local stool = hull(props, "Stool", Vector3.new(2, 2, 2), position + Vector3.new(0, 1, 0))
		rod(stool, "Top", "y", 0.25, 2.1, position + Vector3.new(0, 1.87, 0), WOOD_COLOR, WOOD)
		rod(stool, "Doily", "y", 0.04, 1.7, position + Vector3.new(0, 2, 0), WHITE_COLOR, FABRIC)
		rod(stool, "Column", "y", 1.7, 0.35, position + Vector3.new(0, 0.95, 0), WOOD_COLOR, WOOD)
		egg(stool, "ColumnKnob", Vector3.new(0.7, 0.6, 0.7), position + Vector3.new(0, 1, 0), WOOD_COLOR)
		rod(stool, "Foot", "y", 0.2, 1.6, position + Vector3.new(0, 0.1, 0), WOOD_COLOR, WOOD)
		local calmBox = musicBoxShape(props, "SmallMusicBox", Vector3.new(1.2, 0.7, 1), position + Vector3.new(0, 2.4, 0), SILVER_COLOR, rgb(236, 160, 182))
		addPrompt(calmBox, "Wind up", "Small music box")
		table.insert(calmBoxes, calmBox)
	end

	---------------------------------------------------------------------------
	-- Búvóhelyek: szekrények, amikbe üldözés közben el lehet bújni.
	-- direction: merre nyílik (1 = kelet felé, -1 = nyugat felé)
	---------------------------------------------------------------------------

	local hideSpots = {}
	local closets = {
		{ Vector3.new(-14, 4, -20), -1, TRIM_COLOR }, -- hálószoba
		{ Vector3.new(-14, 4, 23), -1, WOOD_COLOR }, -- nappali
		{ Vector3.new(14, 4, 13), 1, CREAM_COLOR }, -- konyha
		{ Vector3.new(14, 4, -14), 1, DARK_WOOD_COLOR }, -- zeneszoba
	}
	for closetIndex, closet in closets do
		local position, direction, color = closet[1], closet[2], closet[3]
		local part = box(props, "Closet" .. closetIndex, Vector3.new(2.5, 8, 5), position, color, WOOD)
		local shade = color:Lerp(INK_COLOR, 0.35)
		local front = position + Vector3.new(direction * 1.27, 0, 0)
		deco(part, "Cornice", Vector3.new(2.9, 0.35, 5.5), position + Vector3.new(direction * 0.1, 3.95, 0), color, WOOD)
		deco(part, "Plinth", Vector3.new(2.7, 0.5, 5.2), position + Vector3.new(direction * 0.1, -3.75, 0), shade, WOOD)
		deco(part, "Gap", Vector3.new(0.12, 7, 0.1), front, INK_COLOR)
		for _, side in { -1, 1 } do
			local door = front + Vector3.new(0, 0, side * 1.25)
			deco(part, "LowerPanel", Vector3.new(0.1, 3, 1.8), door + Vector3.new(0, -1.7, 0), shade, WOOD)
			deco(part, "LowerInner", Vector3.new(0.14, 2.6, 1.4), door + Vector3.new(0, -1.7, 0), color, WOOD)
			deco(part, "Louver", Vector3.new(0.08, 3, 1.8), door + Vector3.new(0, 1.7, 0), INK_COLOR)
			for slat = 0, 6 do
				tilted(part, "Slat", Vector3.new(0.2, 0.07, 1.75), CFrame.new(door + Vector3.new(0.02 * direction, 0.45 + slat * 0.42, 0)) * CFrame.Angles(0, 0, math.rad(-35 * direction)), color)
			end
			egg(part, "Knob", Vector3.new(0.3, 0.3, 0.3), front + Vector3.new(direction * 0.15, -0.05, side * 0.35), GOLD_COLOR, METAL)
		end
		addPrompt(part, "Hide", "Closet")
		local look = Vector3.new(direction * 10, 0, 0)
		local inside = Vector3.new(position.X, 3, position.Z)
		local outside = inside + Vector3.new(direction * 3.5, 0, 0)
		table.insert(hideSpots, {
			part = part,
			inside = CFrame.lookAt(inside, inside + look),
			outside = CFrame.lookAt(outside, outside + look),
		})
	end

	---------------------------------------------------------------------------
	-- Titkos fülke a nappali déli fala mögött, egy nagy könyvespolccal eltakarva.
	-- Az 1. fejezetben csak bútor; a 2. fejezetben kinyílik.
	---------------------------------------------------------------------------

	local alcoveColor = rgb(70, 62, 70)
	box(structure, "AlcoveFloor", Vector3.new(8, 1, 9), Vector3.new(-26, -0.5, 34.5), STONE_COLOR, Enum.Material.Concrete)
	box(structure, "AlcoveCeiling", Vector3.new(8, 1, 9), Vector3.new(-26, WALL_HEIGHT + 0.5, 34.5), alcoveColor)
	box(structure, "AlcoveWall", Vector3.new(1, WALL_HEIGHT, 9), Vector3.new(-29.5, WALL_HEIGHT / 2, 35), alcoveColor, Enum.Material.Brick)
	box(structure, "AlcoveWall", Vector3.new(1, WALL_HEIGHT, 9), Vector3.new(-22.5, WALL_HEIGHT / 2, 35), alcoveColor, Enum.Material.Brick)
	box(structure, "AlcoveWall", Vector3.new(8, WALL_HEIGHT, 1), Vector3.new(-26, WALL_HEIGHT / 2, 39), alcoveColor, Enum.Material.Brick)
	for _, side in { -1, 1 } do
		deco(structure, "AlcoveSiding", Vector3.new(0.15, WALL_HEIGHT + 1, 9.4), Vector3.new(-26 + side * 4.05, WALL_HEIGHT / 2, 34.8), rgb(196, 176, 184))
	end
	deco(structure, "AlcoveSiding", Vector3.new(8.3, WALL_HEIGHT + 1, 0.15), Vector3.new(-26, WALL_HEIGHT / 2, 39.55), rgb(196, 176, 184))
	Shapes.wedge(structure, "AlcoveRoof", Vector3.new(9.4, 3, 8), CFrame.new(-26, WALL_HEIGHT + 2.3, 36.4) * CFrame.Angles(0, math.rad(180), 0), rgb(92, 66, 92), Enum.Material.Slate)
	-- Karcok a falon: valaki számolta a napokat
	for mark = 0, 9 do
		deco(props, "Scratch", Vector3.new(0.06, 0.8, 0.04), Vector3.new(-24.6 + (mark % 5) * 0.22, 6 - math.floor(mark / 5) * 1.2, 38.48), rgb(190, 180, 186))
	end

	local secretPanel = box(props, "SecretPanel", Vector3.new(6, WALL_HEIGHT, 1), Vector3.new(-26, WALL_HEIGHT / 2, 30), PAPERS.living.base)
	for index = 0, 2 do
		deco(secretPanel, "Stripe", Vector3.new(0.7, 9.5, 0.06), Vector3.new(-28 + index * 2, 4.75, 29.5), PAPERS.living.stripe)
	end
	deco(secretPanel, "Crown", Vector3.new(6, 0.35, 0.35), Vector3.new(-26, 9.82, 29.33), TRIM_COLOR)
	local secretShelf = bookshelf(props, "SecretShelf", 7, 1.4, Vector3.new(-26, 4, 28.7), -1)
	addPrompt(secretShelf, "Listen", "Bookshelf")

	tableShape(props, "AlcoveTable", Vector3.new(3, 2, 2), Vector3.new(-26, 1, 37), DARK_WOOD_COLOR)
	local blackBox = musicBoxShape(props, "BlackBox", Vector3.new(1.4, 0.9, 1.1), Vector3.new(-26, 2.45, 37), rgb(30, 26, 34), rgb(150, 30, 45))
	addPrompt(blackBox, "Pick up", "Black music box")
	local theo = plushie(props, Vector3.new(-28, 1, 37), rgb(75, 80, 100), -1)
	paperTag(theo, -1)

	-- A kliens hangmotorja ezekről a dobozokról tudja, honnan szólhat zene.
	for _, source in { musicBox, blackBox, calmBoxes[1], calmBoxes[2] } do
		CollectionService:AddTag(source, "MusicBox")
	end

	folder.Parent = Workspace

	return {
		folder = folder,
		spawn = spawn,
		companionStart = CFrame.lookAt(Vector3.new(0, 3, 10), Vector3.new(0, 3, 22)),
		lamps = lamps,
		windows = windows,
		cups = cups,
		plushies = plushies,
		kitchenTable = kitchenTable,
		musicBox = musicBox,
		note = note,
		pillow = pillow,
		storageDoor = storageDoor,
		frontDoorKey = frontDoorKey,
		frontDoor = frontDoor,
		calmBoxes = calmBoxes,
		hideSpots = hideSpots,
		secretShelf = secretShelf,
		secretPanel = secretPanel,
		blackBox = blackBox,
	}
end

return MapBuilder
