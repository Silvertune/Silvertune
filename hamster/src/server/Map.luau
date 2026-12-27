--!nonstrict
-- A város: középen a tér a hörcsögnek, körülötte a magos rét, négy irányban egy-egy
-- lezárt környék (répa, sajt, pizza, fánk), a sarkokban színes házak.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FoodLook = require(Shared:WaitForChild("FoodLook"))
local Shapes = require(Shared:WaitForChild("Shapes"))

local Map = {}

local rgb = Color3.fromRGB
local cf = CFrame.new
local WHITE = rgb(255, 255, 255)
local WOOD = rgb(176, 122, 78)
local STONE = rgb(232, 220, 206)
local HEDGE = rgb(92, 190, 92)
local INNER, OUTER, HALF = 56, 106, 32 -- egy környék: a kapuja, a vége és a fél szélessége
local GATE = 16

-- Melyik környék merre van (fok): a répa jobbra, a sajt balra, a pizza szemben, a fánk a kezdőpont mögött.
local SIDES = { carrot = 90, cheese = 270, pizza = 180, donut = 0 }

local folder, blocks

-- Foglalt hely: ide nem kerül étel.
local function reserve(position: Vector3, radius: number)
	table.insert(blocks, { x = position.X, z = position.Z, r = radius })
end

local function solid(name: string, size: Vector3, frame: CFrame)
	Shapes.block(folder, name, size, frame, WHITE, nil, true)
	reserve(frame.Position, math.max(size.X, size.Z) / 2 + 2)
end

local function box(name, size, frame, color, material)
	return Shapes.tilted(folder, name, size, frame, color, material)
end

local function egg(name, size, frame, color, material)
	local part = Shapes.egg(folder, name, size, frame.Position, color, material)
	part.CFrame = frame
	return part
end

local function sign(name: string, text: string, size: Vector3, frame: CFrame, color: Color3, textSize: number)
	local board = box(name, size, frame, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = textSize
	label.TextColor3 = WHITE
	label.TextWrapped = true
	label.Text = text
	label.Parent = gui
	return board
end

local PETALS = { rgb(255, 120, 160), rgb(255, 255, 255), rgb(255, 214, 80), rgb(190, 140, 255), rgb(255, 150, 90) }
local GREENS = { rgb(104, 206, 98), rgb(124, 220, 104), rgb(88, 190, 106) }

-- Lapos korong a földön.
local function disc(name: string, frame: CFrame, across: number, height: number, color: Color3, material: Enum.Material?)
	local part = box(name, Vector3.new(0.1, across, across), CFrame.new(frame.Position.X, height, frame.Position.Z) * CFrame.Angles(0, 0, math.rad(90)), color, material)
	part.Shape = Enum.PartType.Cylinder
	part.CastShadow = false
	return part
end

local function flower(x: number, z: number, size: number, color: Color3)
	Shapes.egg(folder, "Petals", Vector3.new(1.1, 0.4, 1.1) * size, Vector3.new(x, 0.35 * size, z), color)
	Shapes.egg(folder, "Center", Vector3.new(0.45, 0.4, 0.45) * size, Vector3.new(x, 0.5 * size, z), if color == PETALS[3] then rgb(200, 120, 60) else PETALS[3])
end

local function tuft(x: number, z: number, size: number)
	for k = -1, 1 do
		egg("Grass", Vector3.new(0.3, 1.5 - math.abs(k) * 0.4, 0.3) * size, cf(x + k * 0.3 * size, 0.45 * size, z) * CFrame.Angles(0, 0, -k * 0.45), GREENS[k + 2])
	end
end

local function bush(x: number, z: number, size: number, bloom: boolean?)
	for k = -1, 1 do
		local wide = (3.6 - math.abs(k)) * size
		Shapes.egg(folder, "Bush", Vector3.new(wide, wide * 0.85, wide), Vector3.new(x + k * 1.7 * size, wide * 0.32, z + (k % 2) * 0.5), GREENS[k + 2])
		if bloom then
			Shapes.egg(folder, "Bloom", Vector3.new(0.7, 0.7, 0.7) * size, Vector3.new(x + k * 1.7 * size, wide * 0.72, z - 0.5), PETALS[1])
		end
	end
end

-- Fa: gömbölyű lombú (zöld vagy virágzó) vagy fenyő.
local function tree(x: number, z: number, size: number, kind: string)
	Shapes.rod(folder, "Trunk", "y", 7 * size, 1.5 * size, Vector3.new(x, 3.5 * size, z), WOOD)
	if kind == "pine" then
		for k = 0, 4 do
			local wide = (9 - k * 1.7) * size
			Shapes.egg(folder, "Needles", Vector3.new(wide, 4.6 * size, wide), Vector3.new(x, (4.4 + k * 2.3) * size, z), rgb(62 + k * 12, 160 + k * 10, 112))
		end
	else
		local color = if kind == "blossom" then rgb(255, 166, 202) else GREENS[1]
		for k = 0, 4 do
			local angle = k * 1.257
			Shapes.egg(folder, "Leaves", Vector3.new(6, 5.4, 6) * size, Vector3.new(x + math.cos(angle) * 2.7 * size, (7.6 + (k % 2) * 0.9) * size, z + math.sin(angle) * 2.7 * size), color:Lerp(WHITE, (k % 3) * 0.07))
		end
		Shapes.egg(folder, "LeavesTop", Vector3.new(6.6, 5.6, 6.6) * size, Vector3.new(x, 10.6 * size, z), color:Lerp(WHITE, 0.2))
		for k = 0, 5 do
			local angle = k * 1.05 + 0.4
			Shapes.egg(folder, "Fruit", Vector3.new(0.9, 0.9, 0.9) * size, Vector3.new(x + math.cos(angle) * 4.9 * size, (7.4 + (k % 3)) * size, z + math.sin(angle) * 4.9 * size), if kind == "blossom" then WHITE else rgb(255, 92, 84))
		end
	end
	solid("TreeHull", Vector3.new(2, 14, 2) * size, cf(x, 7 * size, z))
end

-- Sövény: tömör alap, a tetején gömbölyű bokrokkal.
local function hedge(name: string, size: Vector3, frame: CFrame, step: number)
	local along = size.X > size.Z
	local length = math.max(size.X, size.Z)
	local depth = math.min(size.X, size.Z)
	box(name, size, frame * cf(0, size.Y / 2, 0), HEDGE:Lerp(rgb(40, 110, 70), 0.25), Enum.Material.LeafyGrass)
	local count = math.max(1, math.floor(length / step))
	for index = 1, count do
		local at = (index - 0.5) / count * length - length / 2
		local wide = step * (1.15 + (index % 3) * 0.08)
		local lump = egg("HedgeTop", if along then Vector3.new(wide, wide * 0.75, depth * 1.5) else Vector3.new(depth * 1.5, wide * 0.75, wide), frame * cf(if along then at else 0, size.Y, if along then 0 else at), GREENS[index % 3 + 1])
		lump.CastShadow = false
	end
end

local HOUSE_COLORS = { rgb(255, 170, 152), rgb(255, 224, 128), rgb(140, 212, 255), rgb(192, 168, 255), rgb(158, 236, 184), rgb(255, 184, 220) }
local ROOFS = { rgb(238, 92, 86), rgb(82, 138, 232), rgb(255, 148, 62), rgb(134, 100, 210) }

local function house(index: number, frame: CFrame, tall: number)
	local wall, roof = HOUSE_COLORS[(index - 1) % #HOUSE_COLORS + 1], ROOFS[(index - 1) % #ROOFS + 1]
	box("Base", Vector3.new(17, 1.2, 14), frame * cf(0, 0.6, 0), STONE, Enum.Material.Cobblestone)
	box("Wall", Vector3.new(16, tall, 13), frame * cf(0, tall / 2, 0), wall)
	box("Band", Vector3.new(16.5, 0.7, 13.5), frame * cf(0, tall - 0.35, 0), WHITE)
	local slope = math.atan2(6, 8)
	for side = -1, 1, 2 do
		-- nyeregtető: két ferde lap, alatta falszínű oromzat
		Shapes.wedge(folder, "Gable", Vector3.new(16, 5.2, 6.8), frame * cf(0, tall + 2.6, side * 3.4) * CFrame.Angles(0, if side == 1 then math.rad(180) else 0, 0), wall)
		box("Roof", Vector3.new(18.6, 0.9, 10.4), frame * cf(0, tall + 2.8, side * 4.1) * CFrame.Angles(side * slope, 0, 0), roof, Enum.Material.RoofShingles)
		box("RoofEdge", Vector3.new(18.9, 1.1, 0.7), frame * cf(0, tall - 0.3, side * 8.2) * CFrame.Angles(side * slope, 0, 0), WHITE)
		local round = box("Attic", Vector3.new(0.4, 2.8, 2.8), frame * cf(side * 8, tall + 2, 0), WHITE)
		round.Shape = Enum.PartType.Cylinder
		local pane = box("AtticGlass", Vector3.new(0.5, 2.1, 2.1), frame * cf(side * 8.02, tall + 2, 0), rgb(150, 220, 255))
		pane.Shape = Enum.PartType.Cylinder
		for depth = -1, 1, 2 do
			box("Corner", Vector3.new(1, tall, 1), frame * cf(side * 7.8, tall / 2, depth * 6.3), WHITE)
		end
		-- ablak kerettel, spalettával és virágládával
		local window = frame * cf(side * 4.7, tall * 0.55, -6.6)
		box("Frame", Vector3.new(4, 4.2, 0.4), window, WHITE)
		box("Glass", Vector3.new(3.3, 3.5, 0.5), window, rgb(150, 220, 255))
		box("BarX", Vector3.new(3.4, 0.3, 0.6), window, WHITE)
		box("BarY", Vector3.new(0.3, 3.6, 0.6), window, WHITE)
		for wing = -1, 1, 2 do
			box("Shutter", Vector3.new(0.9, 4.2, 0.5), window * cf(wing * 2.45, 0, 0), roof)
		end
		box("FlowerBox", Vector3.new(4.2, 1, 1.1), window * cf(0, -2.7, -0.6), WOOD)
		for k = -1, 1 do
			egg("Bloom", Vector3.new(1.4, 1.2, 1.2), window * cf(k * 1.25, -2, -0.6), PETALS[(index + k) % #PETALS + 1])
		end
	end
	local ridge = box("Ridge", Vector3.new(19, 1.3, 1.3), frame * cf(0, tall + 6.1, 0), roof:Lerp(WHITE, 0.35))
	ridge.Shape = Enum.PartType.Cylinder
	-- ajtó íves tetővel és lépcsővel
	box("DoorFrame", Vector3.new(4, 5.8, 0.5), frame * cf(0, 2.9, -6.6), WHITE)
	box("Door", Vector3.new(3.2, 5.4, 0.7), frame * cf(0, 2.7, -6.65), roof)
	for layer, wide in { 4, 3.2 } do
		local arch = box("Arch", Vector3.new(0.4 + layer * 0.12, wide, wide), frame * cf(0, 5.5, -6.6) * CFrame.Angles(0, math.rad(90), 0), if layer == 1 then WHITE else rgb(255, 236, 150))
		arch.Shape = Enum.PartType.Cylinder
	end
	egg("Knob", Vector3.new(0.5, 0.5, 0.5), frame * cf(1, 2.7, -7.1), rgb(255, 222, 110))
	box("Step", Vector3.new(5, 0.7, 2.4), frame * cf(0, 0.35, -7.9), STONE)
	for k = 1, 3 do
		disc("PathStone", frame * cf(math.sin(k * 2) * 0.6, 0, -8.6 - k * 2.4), 2.2, 0.08, STONE)
	end
	box("Chimney", Vector3.new(2, 5.4, 2), frame * cf(4.6, tall + 5, 2), rgb(214, 120, 96), Enum.Material.Brick)
	box("ChimneyTop", Vector3.new(2.6, 0.7, 2.6), frame * cf(4.6, tall + 7.8, 2), WHITE)
	for side = -1, 1, 2 do
		local spot = (frame * cf(side * 6, 0, -8.6)).Position
		bush(spot.X, spot.Z, 0.7, index % 2 == 0)
	end
	solid("HouseHull", Vector3.new(16, 24, 13), frame * cf(0, 12, 0))
end

-- Utcai lámpa.
local function lamp(frame: CFrame)
	local at = frame.Position
	Shapes.rod(folder, "LampPole", "y", 9, 0.5, at + Vector3.new(0, 4.5, 0), Config.Colors.ink)
	Shapes.egg(folder, "LampFoot", Vector3.new(1.8, 1, 1.8), at + Vector3.new(0, 0.2, 0), Config.Colors.ink)
	Shapes.egg(folder, "LampGlobe", Vector3.new(2, 2.2, 2), at + Vector3.new(0, 9.8, 0), rgb(255, 244, 196), Enum.Material.Neon)
	Shapes.egg(folder, "LampCap", Vector3.new(2.2, 0.7, 2.2), at + Vector3.new(0, 10.9, 0), Config.Colors.ink)
end

local function cloud(x: number, y: number, z: number, size: number)
	for _, puff in { { 0, 0, 0, 20 }, { -11, -2, 2, 14 }, { 11, -2, 1, 15 }, { 4, 5, 2, 13 }, { -6, 4, -2, 12 } } do
		local part = Shapes.egg(folder, "Cloud", Vector3.new(puff[4], puff[4] * 0.62, puff[4] * 0.8) * size, Vector3.new(x + puff[1] * size, y + puff[2] * size, z + puff[3] * size), WHITE)
		part.CastShadow = false
	end
end

local function balloon(x: number, y: number, z: number, first: Color3, second: Color3)
	for k = 0, 3 do
		local stripe = egg("Balloon", Vector3.new(24.4 - k * 0.1, 27, 11), cf(x, y, z) * CFrame.Angles(0, k * math.pi / 4, 0), if k % 2 == 0 then first else second)
		stripe.CastShadow = false
	end
	Shapes.rod(folder, "Skirt", "y", 3, 7, Vector3.new(x, y - 13, z), second)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			Shapes.rod(folder, "Rope", "y", 6, 0.3, Vector3.new(x + sx * 2, y - 16.5, z + sz * 2), WHITE)
		end
	end
	Shapes.deco(folder, "Basket", Vector3.new(5.4, 4, 5.4), Vector3.new(x, y - 21, z), WOOD, Enum.Material.WoodPlanks)
end

-- Mancsnyom az úton.
local function paw(frame: CFrame, size: number, color: Color3)
	local function print(x: number, z: number, wide: number, long: number)
		local part = egg("Paw", Vector3.new(wide, 0.12, long) * size, frame * cf(x * size, 0, z * size), color)
		part.CastShadow = false
	end
	print(0, 0.5, 2.2, 1.8)
	for k = 0, 3 do
		print(-1.35 + k * 0.9, -1 - math.sin((k + 0.5) / 4 * math.pi) * 0.5, 0.8, 1.1)
	end
end

-------------------------------------------------------------------------------
-- A környékek díszei; a frame a környék közepe, a kapu a -Z irányban van
-------------------------------------------------------------------------------

local DECOR = {
	carrot = function(frame)
		for row = -3, 3 do
			box("Row", Vector3.new(3, 0.35, 38), frame * cf(row * 8, 0.18, -2), rgb(150, 98, 62), Enum.Material.Ground)
			for k = 0, 3 do
				egg("Clod", Vector3.new(2.6, 0.9, 5.4), frame * cf(row * 8, 0.3, -17 + k * 10), rgb(170, 114, 74))
			end
		end
		-- szalmabálák és madárijesztő
		for _, bale in { { 6, 20 }, { 9.4, 20.6 } } do
			Shapes.rod(folder, "Hay", "y", 2.6, 3.2, (frame * cf(bale[1], 1.3, bale[2])).Position, rgb(255, 214, 104), Enum.Material.Grass)
		end
		local crow = frame * cf(-6, 0, 20)
		box("Pole", Vector3.new(0.6, 8, 0.6), crow * cf(0, 4, 0), WOOD)
		box("Arms", Vector3.new(7, 1.6, 1.4), crow * cf(0, 5.6, 0), rgb(92, 150, 230))
		egg("Shirt", Vector3.new(3, 4, 2), crow * cf(0, 4.6, 0), rgb(92, 150, 230))
		egg("Face", Vector3.new(2.6, 2.6, 2.6), crow * cf(0, 8, 0), rgb(255, 226, 164))
		Shapes.rod(folder, "Brim", "y", 0.4, 4.4, (crow * cf(0, 9, 0)).Position, rgb(214, 150, 74))
		Shapes.rod(folder, "Hat", "y", 1.8, 2.4, (crow * cf(0, 9.9, 0)).Position, rgb(214, 150, 74))
		for eye = -1, 1, 2 do
			egg("Eye", Vector3.new(0.4, 0.5, 0.3), crow * cf(eye * 0.5, 8.2, -1.2), Config.Colors.ink)
		end
		-- pajta
		local barn = frame * cf(18, 0, 20)
		box("Barn", Vector3.new(16, 11, 8), barn * cf(0, 5.5, 0), rgb(222, 84, 76))
		for side = -1, 1, 2 do
			Shapes.wedge(folder, "BarnRoof", Vector3.new(17, 4, 5), barn * cf(0, 13, side * 2.5) * CFrame.Angles(0, if side == 1 then math.rad(180) else 0, 0), WHITE)
		end
		box("BarnDoor", Vector3.new(6, 7, 0.4), barn * cf(0, 3.5, -4.1), WHITE)
		solid("BarnHull", Vector3.new(16, 20, 8), barn * cf(0, 10, 0))
		-- óriási répa
		local giant = frame * cf(-20, 0, 19)
		egg("GiantCarrot", Vector3.new(7, 13, 7), giant * cf(0, 5, 0), rgb(255, 136, 44))
		for k = -1, 1 do
			egg("GiantLeaf", Vector3.new(2, 8, 2), giant * cf(k * 2, 14, 0) * CFrame.Angles(0, 0, -k * 0.4), rgb(92, 194, 84))
		end
		solid("CarrotHull", Vector3.new(6, 16, 6), giant * cf(0, 8, 0))
	end,
	cheese = function(frame)
		local giant = frame * cf(16, 0, 17)
		Shapes.wedge(folder, "GiantCheese", Vector3.new(12, 13, 20), giant * cf(0, 6.5, 0) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 208, 64))
		for _, hole in { { 6, 3, 3.4 }, { 2, 3.5, 2.6 }, { 7, 8, 2.4 }, { -3, 2.4, 2 } } do
			egg("Hole", Vector3.new(hole[3], hole[3], 0.6), giant * cf(hole[1], hole[2], -6), rgb(232, 168, 36))
		end
		solid("CheeseHull", Vector3.new(20, 14, 12), giant * cf(0, 7, 0))
		for _, spot in { { -22, 16, 5 }, { -14, 20, 3.6 }, { -25, -16, 3 } } do
			Shapes.rod(folder, "Wheel", "y", spot[3], spot[3] * 2, (frame * cf(spot[1], spot[3] / 2, spot[2])).Position, rgb(255, 190, 74))
			Shapes.rod(folder, "WheelTop", "y", 0.4, spot[3] * 1.7, (frame * cf(spot[1], spot[3] + 0.1, spot[2])).Position, rgb(255, 226, 140))
			solid("WheelHull", Vector3.new(spot[3] * 1.7, 12, spot[3] * 1.7), frame * cf(spot[1], 6, spot[2]))
		end
	end,
	pizza = function(frame)
		for x = -3, 3 do
			for z = -2, 2 do
				if (x + z) % 2 == 0 then
					box("Tile", Vector3.new(8, 0.16, 8), frame * cf(x * 8, 0.1, z * 8), rgb(255, 132, 116))
				end
			end
		end
		local shop = frame * cf(0, 0, 20)
		box("Pizzeria", Vector3.new(26, 11, 8), shop * cf(0, 5.5, 0), rgb(255, 240, 214))
		for k = -3, 3 do
			box("Awning", Vector3.new(3.7, 0.6, 4), shop * cf(k * 3.7, 8.6, -5.4) * CFrame.Angles(math.rad(-20), 0, 0), if k % 2 == 0 then rgb(226, 74, 58) else WHITE)
		end
		sign("PizzaSign", "PIZZA", Vector3.new(14, 4, 0.6), shop * cf(0, 13, -3.6), rgb(226, 74, 58), 130)
		solid("PizzeriaHull", Vector3.new(26, 20, 8), shop * cf(0, 10, 0))
		for side = -1, 1, 2 do
			local top = frame * cf(side * 24, 0, 0)
			Shapes.rod(folder, "Table", "y", 0.5, 6, (top * cf(0, 2.6, 0)).Position, WHITE)
			Shapes.rod(folder, "TableLeg", "y", 2.6, 0.8, (top * cf(0, 1.3, 0)).Position, WOOD)
			Shapes.rod(folder, "Umbrella", "y", 7, 0.4, (top * cf(0, 5, 0)).Position, WHITE)
			egg("Shade", Vector3.new(9, 2.6, 9), top * cf(0, 8.6, 0), rgb(226, 74, 58))
			solid("TableHull", Vector3.new(5, 10, 5), top * cf(0, 5, 0))
		end
	end,
	donut = function(frame)
		-- óriási fánk: körbe rakott gömbök
		local giant = frame * cf(0, 9.5, 20)
		for k = 1, 14 do
			local angle = k / 14 * math.pi * 2
			local spot = giant * cf(math.cos(angle) * 6.4, math.sin(angle) * 6.4, 0)
			egg("Dough", Vector3.new(5.6, 5.6, 5), spot, rgb(232, 176, 104))
			egg("Icing", Vector3.new(5, 5, 4.6), spot * cf(0, 0, -0.8), rgb(255, 128, 180))
			box("Sprinkle", Vector3.new(0.5, 1.5, 0.4), spot * cf(0, 0, -3.1) * CFrame.Angles(0, 0, k * 1.9), HOUSE_COLORS[k % 6 + 1])
		end
		for k = 1, 40 do
			local spot = frame * cf(math.random() * 56 - 28, 0.12, math.random() * 42 - 21) * CFrame.Angles(0, k * 1.7, 0)
			local bit = box("GroundSprinkle", Vector3.new(1.6, 0.1, 0.45), spot, HOUSE_COLORS[k % 6 + 1]:Lerp(WHITE, 0.15))
			bit.CastShadow = false
		end
		solid("DonutHull", Vector3.new(18, 20, 5), frame * cf(0, 10, 20))
		for index, spot in { { -22, 14 }, { 22, 14 }, { -25, -14 }, { 25, -14 } } do
			local base = frame * cf(spot[1], 0, spot[2])
			Shapes.rod(folder, "Stick", "y", 9, 0.8, (base * cf(0, 4.5, 0)).Position, WHITE)
			local candy = box("Lolly", Vector3.new(1.4, 7, 7), base * cf(0, 11, 0) * CFrame.Angles(0, math.rad(90), 0), HOUSE_COLORS[index])
			candy.Shape = Enum.PartType.Cylinder
			local swirl = box("Swirl", Vector3.new(1.6, 4, 4), base * cf(0, 11, 0) * CFrame.Angles(0, math.rad(90), 0), WHITE)
			swirl.Shape = Enum.PartType.Cylinder
			solid("LollyHull", Vector3.new(2, 14, 2), base * cf(0, 7, 0))
		end
	end,
}

local TRIMS = { carrot = rgb(255, 138, 52), cheese = rgb(244, 172, 32), pizza = rgb(236, 82, 66), donut = rgb(255, 112, 172) }
local GROUNDS = { carrot = rgb(196, 146, 98), cheese = rgb(255, 232, 150), pizza = rgb(255, 244, 226), donut = rgb(255, 206, 228) }

local function area(food)
	local side = CFrame.Angles(0, math.rad(SIDES[food.Id]), 0)
	local middle, depth = (INNER + OUTER) / 2, OUTER - INNER
	local center = side * cf(0, 0, middle)
	box("Ground", Vector3.new(HALF * 2, 0.1, depth), center * cf(0, 0.05, 0), GROUNDS[food.Id])
	box("GroundRim", Vector3.new(HALF * 2 - 3, 0.12, 1), center * cf(0, 0.07, -depth / 2 + 2.4), WHITE)
	box("Path", Vector3.new(12, 0.12, INNER - Config.Plaza + 4), side * cf(0, 0.06, (INNER + Config.Plaza) / 2 - 1), rgb(255, 236, 196))
	-- sövény körben, elöl kapuval
	local front = HALF - GATE / 2
	for sign2 = -1, 1, 2 do
		for _, wall in {
			{ Vector3.new(front, 5, 3), cf(sign2 * (GATE / 2 + front / 2), 0, INNER) },
			{ Vector3.new(3, 5, depth), cf(sign2 * HALF, 0, middle) },
		} do
			hedge("Hedge", wall[1], side * wall[2], 5.4)
			Shapes.block(folder, "HedgeHull", wall[1] + Vector3.new(0, 35, 0), side * wall[2] * cf(0, 20, 0), WHITE, nil, true)
		end
		local post = side * cf(sign2 * (GATE / 2 + 1), 0, INNER)
		for k = 0, 5 do
			Shapes.rod(folder, "Post", "y", 2.1, 2.2, (post * cf(0, 1.05 + k * 2.1, 0)).Position, if k % 2 == 0 then WHITE else TRIMS[food.Id])
		end
		egg("PostTop", Vector3.new(3, 3, 3), post * cf(0, 13.6, 0), Config.Colors.sun)
	end
	box("NameFrame", Vector3.new(GATE + 3, 4.6, 0.7), side * cf(0, 11.4, INNER - 0.7), WHITE)
	sign("Name", string.upper(food.Place), Vector3.new(GATE + 2, 3.7, 0.8), side * cf(0, 11.4, INNER - 0.8), TRIMS[food.Id], 66)
	FoodLook.build(food.Id, side * cf(0, 16.6, INNER) * CFrame.Angles(0, 0, 0.12), 2.6, folder)
	for k = 1, 3 do
		paw(side * cf(if k % 2 == 0 then 1.6 else -1.6, 0.19, Config.Plaza + 1 + k * 6.5) * CFrame.Angles(0, math.rad(180), 0), 1.1, rgb(240, 200, 146))
	end
	for edge = -1, 1, 2 do
		box("Curb", Vector3.new(0.7, 0.35, INNER - Config.Plaza - 2), side * cf(edge * 6.2, 0.15, (INNER + Config.Plaza) / 2 + 0.6), STONE)
	end
	DECOR[food.Id](center)

	-- A zárt kapu: eltűnik, ha elég nagy a hörcsög.
	local gate = Shapes.block(folder, "Gate", Vector3.new(GATE, 9.6, 1), side * cf(0, 4.8, INNER), Config.Colors.sky, Enum.Material.SmoothPlastic)
	gate.Transparency = 0.35
	local ghost = Shapes.block(folder, "GateHull", Vector3.new(GATE, 40, 1), side * cf(0, 20, INNER), WHITE, nil, true)
	local board = sign("GateSign", "GROW HIM TO " .. Config.Stages[food.Stage].Name .. " SIZE", Vector3.new(GATE - 2, 5, 0.3), side * cf(0, 5, INNER - 0.8), Config.Colors.ink, 72)
	return { id = food.Id, side = side, parts = { gate, ghost, board } }
end

-- Benne van-e a pont a környékben.
local function insideArea(zone, position: Vector3): boolean
	local degrees = SIDES[zone.id]
	local across = if degrees == 0 or degrees == 180 then position.X else position.Z
	local along = if degrees == 0 then position.Z elseif degrees == 180 then -position.Z elseif degrees == 90 then position.X else -position.X
	return math.abs(across) < HALF and along > INNER
end

function Map.build()
	folder = Instance.new("Folder")
	folder.Name = "Map"
	blocks = {}

	-- Napos délután: meleg napfény, kékes árnyék, puha felhők.
	Lighting.ClockTime = 14.6
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 3
	Lighting.ExposureCompensation = 0.1
	Lighting.LightingStyle = Enum.LightingStyle.Realistic
	Lighting.PrioritizeLightingQuality = true
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35
	Lighting.Ambient = rgb(96, 92, 118)
	Lighting.OutdoorAmbient = rgb(146, 150, 180)
	Lighting.ColorShift_Top = rgb(255, 236, 200)
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.5
	local function effect(class: string, parent: Instance, settings)
		local item = Instance.new(class)
		item.Name = "Hamster" .. class
		for key, value in settings do
			item[key] = value
		end
		item.Parent = parent
	end
	effect("Atmosphere", Lighting, { Density = 0.24, Offset = 0.1, Color = rgb(206, 230, 255), Decay = rgb(255, 214, 190), Glare = 0.2, Haze = 0.8 })
	effect("BloomEffect", Lighting, { Intensity = 0.35, Size = 20, Threshold = 1.6 })
	effect("SunRaysEffect", Lighting, { Intensity = 0.05, Spread = 0.6 })
	effect("ColorCorrectionEffect", Lighting, { Saturation = 0.14, Contrast = 0.06, TintColor = rgb(255, 252, 244) })

	local size = Config.Edge * 2
	Shapes.box(folder, "Floor", Vector3.new(size + 120, 4, size + 120), Vector3.new(0, -2, 0), rgb(126, 208, 104), Enum.Material.Grass)
	Shapes.rod(folder, "Plaza", "y", 0.2, Config.Plaza * 2, Vector3.new(0, 0.08, 0), rgb(255, 224, 178))
	Shapes.rod(folder, "PlazaRing", "y", 0.2, Config.Plaza * 2 + 3, Vector3.new(0, 0.02, 0), rgb(240, 150, 118))
	Shapes.rod(folder, "PlazaInner", "y", 0.2, 22, Vector3.new(0, 0.12, 0), rgb(255, 240, 210))

	-- tér: csíkos szegély, sugarasan kirakott kövek
	for k = 1, 48 do
		local angle = k / 48 * math.pi * 2
		local spoke = CFrame.Angles(0, angle, 0)
		box("PlazaEdge", Vector3.new(3.5, 0.5, 1.6), spoke * cf(0, 0.12, Config.Plaza + 0.6), if k % 2 == 0 then WHITE else Config.Colors.berry)
		if k % 3 == 0 then
			local tile = egg("PlazaTile", Vector3.new(2.2, 0.12, 6), spoke * cf(0, 0.2, 16), if k % 2 == 0 then rgb(255, 196, 140) else rgb(255, 214, 120))
			tile.CastShadow = false
		end
	end
	paw(cf(0, 0.24, 0), 3.4, rgb(255, 206, 150))

	-- élet a füvön: világosabb foltok, virágok, fűcsomók
	for k = 1, 46 do
		local angle, far = k * 2.4, 32 + (k * 7.3) % 22
		local x, z = math.cos(angle) * far, math.sin(angle) * far
		if math.abs(x) > 9 and math.abs(z) > 9 then
			if k % 5 == 0 then
				disc("Lawn", cf(x, 0, z), 9 + k % 7, 0.02 + k * 0.0005, rgb(150, 224, 116), Enum.Material.Grass)
			elseif k % 2 == 0 then
				tuft(x, z, 0.9)
			else
				for petal = 0, 2 do
					flower(x + math.cos(petal * 2.1) * 1.3, z + math.sin(petal * 2.1) * 1.3, 0.8, PETALS[k % #PETALS + 1])
				end
			end
		end
	end
	for index, spot in { { 150, 118, -190, 1.5 }, { -170, 104, -160, 1.2 }, { -60, 136, -230, 1.7 }, { 210, 110, 40, 1.4 }, { -220, 124, 70, 1.6 }, { 70, 128, 220, 1.5 }, { -120, 108, 200, 1.2 } } do
		cloud(spot[1], spot[2], spot[3], spot[4])
	end
	balloon(-88, 78, -112, Config.Colors.berry, WHITE)
	balloon(118, 92, -84, Config.Colors.sun, rgb(255, 146, 70))
	balloon(104, 74, 116, Config.Colors.sky, WHITE)

	for turn = 0, 3 do
		local side = CFrame.Angles(0, math.rad(turn * 90), 0)
		Shapes.block(folder, "EdgeHull", Vector3.new(size + 8, 60, 4), side * cf(0, 30, Config.Edge + 2), WHITE, nil, true)
		hedge("EdgeHedge", Vector3.new(size + 4, 7, 4), side * cf(0, 0, Config.Edge + 2), 9)
		-- dombok a háttérben
		for k = -1, 1 do
			egg("Hill", Vector3.new(110, 46, 60), side * cf(k * 80, -4, Config.Edge + 42), rgb(146 + k * 10, 220, 118), Enum.Material.Grass)
			for pine = -1, 1 do
				local top = (side * cf(k * 80 + pine * 17, 0, Config.Edge + 36 + math.abs(pine) * 4)).Position
				Shapes.egg(folder, "FarPine", Vector3.new(9, 15, 9), top + Vector3.new(0, 23 - math.abs(pine) * 2, 0), rgb(76, 172, 112))
				Shapes.egg(folder, "FarPine", Vector3.new(6, 11, 6), top + Vector3.new(0, 30 - math.abs(pine) * 2, 0), rgb(98, 190, 122))
			end
		end
		-- a sarok házai és fái
		house(turn * 3 + 1, side * cf(58, 0, 58) * CFrame.Angles(0, math.rad(45), 0), 11)
		house(turn * 3 + 2, side * cf(92, 0, 56), 13)
		house(turn * 3 + 3, side * cf(56, 0, 92) * CFrame.Angles(0, math.rad(90), 0), 12)
		for index, spot in { { 88, 84, 1.3 }, { 40, 72, 0.9 }, { 74, 40, 0.9 }, { 74, 98, 1 }, { 100, 70, 0.9 } } do
			local place = (side * cf(spot[1], 0, spot[2])).Position
			tree(place.X, place.Z, spot[3], if index == 1 or index == 4 then "pine" elseif index % 2 == 0 then "leafy" else "blossom")
		end
		for index, spot in { { 70, 70 }, { 77, 62 }, { 62, 78 }, { 98, 98 }, { 46, 100 }, { 100, 44 }, { 80, 96 }, { 44, 60 }, { 60, 44 } } do
			local place = (side * cf(spot[1], 0, spot[2])).Position
			if index % 2 == 0 then
				bush(place.X, place.Z, 1.1, true)
			else
				for petal = 0, 4 do
					flower(place.X + math.cos(petal * 1.26) * 1.8, place.Z + math.sin(petal * 1.26) * 1.8, 1, PETALS[(index + petal % 2) % #PETALS + 1])
				end
				tuft(place.X, place.Z, 1.2)
			end
		end
		-- lámpák, köztük zászlófüzér
		local from, to = side * cf(35, 0, 51), side * cf(51, 0, 35)
		lamp(from)
		lamp(to)
		for k = 1, 9 do
			local share = k / 10
			local spot = from.Position + (to.Position - from.Position) * share + Vector3.new(0, 9 - math.sin(share * math.pi) * 2.2, 0)
			local flag = Shapes.wedge(folder, "Flag", Vector3.new(0.12, 1.5, 1.3), CFrame.new(spot) * side * CFrame.Angles(0, math.rad(135), 0) * CFrame.Angles(math.rad(180), 0, 0), PETALS[k % #PETALS + 1])
			flag.CastShadow = false
		end
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(14, 0.4, 5)
	spawn.CFrame = cf(0, 0.1, 30)
	spawn.Color = Config.Colors.sky
	spawn.Material = Enum.Material.SmoothPlastic
	paw(cf(0, 0.36, 30), 1.2, WHITE)
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = folder

	-- A hörcsög láthatatlan teste: ennek lehet nekimenni. A látványt a kliens rajzolja.
	local hull = Shapes.block(folder, "Hull", Vector3.new(4, 2, 2), CFrame.Angles(0, 0, math.rad(90)), WHITE, nil, true)
	hull.Shape = Enum.PartType.Cylinder

	local zones = {}
	for _, food in Config.Foods do
		if SIDES[food.Id] then
			zones[food.Id] = area(food)
		end
	end
	local foods = Instance.new("Folder")
	foods.Name = "Foods"
	foods.Parent = folder
	folder.Parent = workspace

	return { folder = folder, foods = foods, hull = hull, zones = zones, blocks = blocks, spawn = spawn }
end

-- Kinyitja vagy bezárja a kapukat a hörcsög mérete szerint.
function Map.setGates(map, stage: number)
	for _, food in Config.Foods do
		local zone = map.zones[food.Id]
		if zone then
			local open = stage >= food.Stage
			for index, part in zone.parts do
				part.CanCollide = index < 3 and not open
				part.Transparency = if open or index == 2 then 1 elseif index == 1 then 0.35 else 0
				local gui = part:FindFirstChildOfClass("SurfaceGui")
				if gui then
					gui.Enabled = not open
				end
			end
		end
	end
end

-- Olyan környékben áll-e, ami ekkora hörcsögnél zárva van.
function Map.locked(map, position: Vector3, stage: number): boolean
	for _, food in Config.Foods do
		local zone = map.zones[food.Id]
		if zone and stage < food.Stage and insideArea(zone, position) then
			return true
		end
	end
	return false
end

-- Véletlen szabad hely az ételnek. A mag a réten terem, a többi a saját környékén.
function Map.point(map, id: string, radius: number): Vector3
	local zone = map.zones[id]
	local spot = Vector3.new(0, 0, 0)
	for _ = 1, 12 do
		if zone then
			local across, along = math.random() * (HALF * 2 - 8) - HALF + 4, INNER + 4 + math.random() * (OUTER - INNER - 8)
			spot = (zone.side * cf(across, 0, along)).Position
		else
			local inner = math.max(9, radius + 7)
			local angle, far = math.random() * math.pi * 2, inner + math.random() * (Config.Meadow - inner)
			spot = Vector3.new(math.cos(angle) * far, 0, math.sin(angle) * far)
		end
		local free = true
		for _, block in map.blocks do
			local dx, dz = block.x - spot.X, block.z - spot.Z
			if dx * dx + dz * dz < block.r * block.r then
				free = false
				break
			end
		end
		if free then
			break
		end
	end
	return spot
end

return Map
