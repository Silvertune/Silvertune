--!nonstrict
-- A város: középen a tér a hörcsögnek, körülötte a magos rét, négy irányban egy-egy
-- lezárt környék (répa, sajt, pizza, fánk), a sarkokban színes házak.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Shapes = require(Shared:WaitForChild("Shapes"))

local Map = {}

local rgb = Color3.fromRGB
local cf = CFrame.new
local WHITE = rgb(255, 255, 255)
local WOOD = rgb(176, 122, 78)
local HEDGE = rgb(86, 178, 92)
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

local function tree(x: number, z: number, size: number, color: Color3)
	Shapes.rod(folder, "Trunk", "y", 6 * size, 1.6 * size, Vector3.new(x, 3 * size, z), WOOD)
	Shapes.egg(folder, "Leaves", Vector3.new(9, 8, 9) * size, Vector3.new(x, 8 * size, z), color)
	Shapes.egg(folder, "Leaves", Vector3.new(6, 5, 6) * size, Vector3.new(x + 1.5 * size, 11.5 * size, z), color:Lerp(WHITE, 0.15))
	solid("TreeHull", Vector3.new(2, 14, 2) * size, cf(x, 7 * size, z))
end

local HOUSE_COLORS = { rgb(255, 176, 160), rgb(255, 226, 140), rgb(160, 220, 255), rgb(196, 176, 255), rgb(170, 236, 190), rgb(255, 190, 224) }
local ROOFS = { rgb(224, 92, 88), rgb(84, 134, 214), rgb(240, 146, 66), rgb(126, 98, 190) }

local function house(index: number, frame: CFrame, tall: number)
	local wall, roof = HOUSE_COLORS[(index - 1) % #HOUSE_COLORS + 1], ROOFS[(index - 1) % #ROOFS + 1]
	box("Wall", Vector3.new(16, tall, 13), frame * cf(0, tall / 2, 0), wall)
	for side = -1, 1, 2 do
		Shapes.wedge(folder, "Roof", Vector3.new(18, 6, 8), frame * cf(0, tall + 3, side * 4) * CFrame.Angles(0, if side == 1 then math.rad(180) else 0, 0), roof)
		box("Window", Vector3.new(3.4, 3.4, 0.4), frame * cf(side * 4.8, tall * 0.55, -6.6), rgb(206, 240, 255))
		box("Sill", Vector3.new(4, 0.5, 0.9), frame * cf(side * 4.8, tall * 0.55 - 1.9, -6.7), WHITE)
	end
	box("Door", Vector3.new(3.2, 5.4, 0.4), frame * cf(0, 2.7, -6.6), roof)
	egg("Knob", Vector3.new(0.5, 0.5, 0.5), frame * cf(1, 2.7, -7), rgb(255, 222, 110))
	box("Chimney", Vector3.new(2, 5, 2), frame * cf(4.6, tall + 5, 2), roof:Lerp(WHITE, 0.3))
	solid("HouseHull", Vector3.new(16, 24, 13), frame * cf(0, 12, 0))
end

-------------------------------------------------------------------------------
-- A környékek díszei; a frame a környék közepe, a kapu a -Z irányban van
-------------------------------------------------------------------------------

local DECOR = {
	carrot = function(frame)
		for row = -3, 3 do
			box("Row", Vector3.new(3, 0.35, 38), frame * cf(row * 8, 0.18, -2), rgb(150, 98, 62))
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

local GROUNDS = { carrot = rgb(196, 146, 98), cheese = rgb(255, 232, 150), pizza = rgb(255, 244, 226), donut = rgb(255, 206, 228) }

local function area(food)
	local side = CFrame.Angles(0, math.rad(SIDES[food.Id]), 0)
	local middle, depth = (INNER + OUTER) / 2, OUTER - INNER
	local center = side * cf(0, 0, middle)
	box("Ground", Vector3.new(HALF * 2, 0.1, depth), center * cf(0, 0.05, 0), GROUNDS[food.Id])
	box("Path", Vector3.new(12, 0.12, INNER - Config.Plaza + 4), side * cf(0, 0.06, (INNER + Config.Plaza) / 2 - 1), rgb(255, 236, 196))
	-- sövény körben, elöl kapuval
	local front = HALF - GATE / 2
	for sign2 = -1, 1, 2 do
		for _, wall in {
			{ Vector3.new(front, 5, 3), cf(sign2 * (GATE / 2 + front / 2), 0, INNER) },
			{ Vector3.new(3, 5, depth), cf(sign2 * HALF, 0, middle) },
		} do
			box("Hedge", wall[1], side * wall[2] * cf(0, 2.5, 0), HEDGE)
			Shapes.block(folder, "HedgeHull", wall[1] + Vector3.new(0, 35, 0), side * wall[2] * cf(0, 20, 0), WHITE, nil, true)
		end
		box("Post", Vector3.new(2, 12, 2), side * cf(sign2 * (GATE / 2 + 1), 6, INNER), GROUNDS[food.Id])
		egg("PostTop", Vector3.new(3, 3, 3), side * cf(sign2 * (GATE / 2 + 1), 13, INNER), Config.Colors.sun)
	end
	sign("Name", string.upper(food.Place), Vector3.new(GATE + 2, 3.4, 0.8), side * cf(0, 11.4, INNER - 0.8), Config.Colors.berry, 62)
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

	Lighting.ClockTime = 13.5
	Lighting.Brightness = 2.4
	Lighting.ExposureCompensation = 0
	Lighting.Ambient = rgb(120, 116, 136)
	Lighting.OutdoorAmbient = rgb(160, 160, 176)
	Lighting.FogColor = rgb(176, 224, 255)
	Lighting.FogStart = 260
	Lighting.FogEnd = 900

	local size = Config.Edge * 2
	Shapes.box(folder, "Floor", Vector3.new(size + 120, 4, size + 120), Vector3.new(0, -2, 0), rgb(134, 214, 116))
	Shapes.rod(folder, "Plaza", "y", 0.2, Config.Plaza * 2, Vector3.new(0, 0.08, 0), rgb(255, 224, 178))
	Shapes.rod(folder, "PlazaRing", "y", 0.2, Config.Plaza * 2 + 3, Vector3.new(0, 0.02, 0), rgb(240, 176, 128))
	Shapes.rod(folder, "PlazaInner", "y", 0.2, 22, Vector3.new(0, 0.12, 0), rgb(255, 240, 210))

	for turn = 0, 3 do
		local side = CFrame.Angles(0, math.rad(turn * 90), 0)
		Shapes.block(folder, "EdgeHull", Vector3.new(size + 8, 60, 4), side * cf(0, 30, Config.Edge + 2), WHITE, nil, true)
		box("EdgeHedge", Vector3.new(size + 4, 7, 4), side * cf(0, 3.5, Config.Edge + 2), HEDGE)
		-- dombok a háttérben
		for k = -1, 1 do
			egg("Hill", Vector3.new(110, 46, 60), side * cf(k * 80, -4, Config.Edge + 42), rgb(150 + k * 10, 222, 134))
		end
		-- a sarok házai és fái
		house(turn * 3 + 1, side * cf(58, 0, 58) * CFrame.Angles(0, math.rad(45), 0), 11)
		house(turn * 3 + 2, side * cf(92, 0, 56), 13)
		house(turn * 3 + 3, side * cf(56, 0, 92) * CFrame.Angles(0, math.rad(90), 0), 12)
		for index, spot in { { 88, 84, 1.3 }, { 40, 72, 0.9 }, { 74, 40, 0.9 }, { 74, 98, 1 }, { 100, 70, 0.9 } } do
			local place = (side * cf(spot[1], 0, spot[2])).Position
			tree(place.X, place.Z, spot[3], if index % 2 == 0 then rgb(108, 202, 104) else rgb(255, 170, 200))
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
