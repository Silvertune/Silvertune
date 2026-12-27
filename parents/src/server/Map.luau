--!nonstrict
-- Az utca: hat ház két sorban, elöl nyitva, mint egy babaház, hogy az utcáról is látsszon a káosz.
-- Minden háznak saját helyi koordinátái vannak: a közepe a padló közepe, +Z az utca felé néz.

local Shapes = require(script.Parent:WaitForChild("Shapes"))
local Decor = require(script.Parent:WaitForChild("Decor"))

local Map = {}

local rgb = Color3.fromRGB
local v3 = Vector3.new
local GRASS = Enum.Material.Grass
local PLANKS = Enum.Material.WoodPlanks
local NEON = Enum.Material.Neon
local WHITE = rgb(255, 255, 255)
local INK = rgb(52, 44, 66)
local WOOD = rgb(206, 158, 104)
local PAINT = {
	{ wall = rgb(255, 206, 120), roof = rgb(232, 96, 84) },
	{ wall = rgb(158, 214, 246), roof = rgb(74, 112, 196) },
	{ wall = rgb(255, 176, 190), roof = rgb(176, 86, 160) },
	{ wall = rgb(170, 228, 166), roof = rgb(58, 146, 112) },
	{ wall = rgb(206, 186, 250), roof = rgb(112, 84, 190) },
	{ wall = rgb(255, 190, 146), roof = rgb(214, 104, 52) },
}
local CRAYONS = { rgb(236, 64, 74), rgb(58, 128, 240), rgb(60, 180, 90), rgb(255, 170, 40), rgb(170, 80, 220) }

-- Felirat egy tábla elején (a tábla saját -Z oldalán)
local function write(board, text: string, size: number, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = size
	label.TextWrapped = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	gui.Parent = board
	return label
end

local function tree(parent, x: number, z: number, size: number)
	Shapes.box(parent, "Trunk", v3(1.4, 6 * size, 1.4), v3(x, 3 * size, z), rgb(150, 104, 72))
	Shapes.egg(parent, "Leaves", v3(8, 7, 8) * size, v3(x, 8 * size, z), rgb(98, 190, 96))
	Shapes.egg(parent, "Leaves", v3(5.5, 5, 5.5) * size, v3(x + 1.6, 10.4 * size, z + 1), rgb(124, 210, 108))
	Shapes.egg(parent, "Leaves", v3(5, 4.4, 5) * size, v3(x - 2.6 * size, 8.8 * size, z + 1.4), rgb(110, 200, 100))
	for apple = 0, 4 do
		local angle = apple * 1.3
		Shapes.egg(parent, "Apple", v3(0.9, 0.9, 0.9), v3(x + math.cos(angle) * 3.7 * size, (7.2 + apple % 3) * size, z + math.sin(angle) * 3.7 * size), rgb(240, 74, 74))
	end
end

local function buildHome(folder, index: number, x: number, z: number, turn: number)
	local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, turn, 0)
	local model = Instance.new("Folder")
	model.Name = "Home" .. index
	model.Parent = folder
	local paint = PAINT[index]
	local home = { index = index, frame = frame, model = model, scribbles = {}, splats = {}, papers = {} }

	local function at(px, py, pz)
		return frame * v3(px, py, pz)
	end
	local function solid(name, size, px, py, pz, color, material)
		return Shapes.block(model, name, size, frame * CFrame.new(px, py, pz), color, material)
	end
	local function deco(name, size, px, py, pz, color, material, rotation, parent)
		return Shapes.tilted(parent or model, name, size, frame * CFrame.new(px, py, pz) * (rotation or CFrame.new(0, 0, 0)), color, material)
	end
	local FRONT = CFrame.Angles(0, math.pi, 0) -- hogy a felirat az utca felé nézzen

	-- Padló, falak
	deco("Floor", v3(40, 0.2, 30), 0, 0.02, 0, rgb(236, 200, 150), PLANKS)
	deco("KitchenFloor", v3(15, 0.2, 12), -12, 0.08, -8.5, rgb(230, 242, 246))
	deco("BedroomFloor", v3(16, 0.2, 13), 12, 0.08, -8.5, rgb(188, 170, 236))
	solid("BackWall", v3(41, 11, 1), 0, 5.5, -15.5, paint.wall)
	for _, side in { -1, 1 } do
		solid("SideWall", v3(1, 8, 31), side * 20.5, 4, 0, paint.wall)
		deco("WallTop", v3(1.4, 0.4, 31.4), side * 20.5, 8.2, 0, WHITE)
		solid("FrontWall", v3(14, 2.4, 1), side * 13.5, 1.2, 15, paint.wall)
		deco("FrontTop", v3(14.4, 0.4, 1.4), side * 13.5, 2.6, 15, WHITE)
		solid("Post", v3(1.3, 4, 1.3), side * 6, 2, 15, WHITE)
		Shapes.egg(model, "PostBall", v3(1.8, 1.8, 1.8), at(side * 6, 4.7, 15), paint.roof)
		-- Oromfal és tető a hátsó fal fölött
		Shapes.wedge(model, "Gable", v3(1, 8, 20.5), frame * CFrame.new(side * 10.25, 15, -15.5) * CFrame.Angles(0, math.rad(-90 * side), 0), paint.wall)
		deco("Roof", v3(23.5, 0.9, 7), side * 10.9, 15.2, -14.5, paint.roof, nil, CFrame.Angles(0, 0, math.rad(-21.3 * side)))
	end
	for _, side in { -1, 1 } do
		deco("Window", v3(3.4, 4, 0.3), side * -1.4, 7.6, -14.9, rgb(190, 232, 255))
	end
	deco("WindowSill", v3(7, 0.4, 0.8), 0, 5.4, -14.7, WHITE)
	deco("Chimney", v3(2.6, 7, 2.6), 13, 17.5, -16, rgb(196, 104, 88), Enum.Material.Brick)

	-- Névtábla az oromfalon: az utcáról is látszik, és nem takarja el a szobákat
	local board = deco("Board", v3(17, 3.6, 0.6), 0, 12.6, -14.6, paint.roof, nil, FRONT)
	home.sign = write(board, "", 58, WHITE)

	-- Konyha
	solid("Counter", v3(12, 3, 2.6), -10, 1.5, -13.4, rgb(255, 250, 240))
	deco("CounterTop", v3(12.4, 0.3, 3), -10, 3.1, -13.4, WOOD)
	solid("Fridge", v3(3.2, 7, 2.8), -18, 3.5, -13.3, rgb(196, 226, 232))
	deco("FridgeLine", v3(3.3, 0.12, 0.1), -18, 4.6, -11.88, INK)
	Shapes.rod(model, "Jar", "y", 1.8, 1.7, at(-12, 4.1, -13.2), rgb(255, 150, 130))
	Shapes.rod(model, "JarLid", "y", 0.4, 1.9, at(-12, 5.2, -13.2), WOOD)
	for cookie = 0, 3 do
		Shapes.rod(model, "Cookie", "y", 0.25, 0.9, at(-9.6 + cookie * 0.5, 3.4 + cookie * 0.14, -13), rgb(198, 134, 76))
	end
	-- Nappali: tévé a bal falnál, babzsák előtte, kanapé
	deco("TvStand", v3(2, 1.6, 7), -19, 0.8, 5, WOOD)
	deco("Tv", v3(0.5, 4.2, 7.4), -19.4, 4, 5, INK)
	deco("Screen", v3(0.2, 3.6, 6.8), -19.1, 4, 5, rgb(120, 214, 255), NEON)
	Shapes.egg(model, "Beanbag", v3(4.4, 2.6, 4.4), at(-14, 0.9, 5), rgb(255, 120, 150))
	solid("Couch", v3(3.6, 1.8, 9), -7.8, 0.9, 5, rgb(232, 88, 82), Enum.Material.Fabric)
	solid("CouchBack", v3(1.1, 3.8, 9), -5.6, 1.9, 5, rgb(208, 72, 72), Enum.Material.Fabric)
	for _, side in { -1, 1 } do
		deco("CouchArm", v3(3.8, 2.6, 1), -7.7, 1.3, 5 + side * 4.7, rgb(208, 72, 72), Enum.Material.Fabric)
	end
	-- Rajzolós fal és hangfal
	deco("Canvas", v3(0.2, 5.6, 11), 19.9, 4, 6, rgb(255, 252, 244))
	solid("Boombox", v3(4, 2.2, 1.6), 15, 1.1, 0, INK)
	for _, side in { -1, 1 } do
		Shapes.rod(model, "Speaker", "z", 0.3, 1.5, at(15 + side * 1.1, 1.1, 0.85), rgb(255, 206, 80))
	end

	-- A szülők szobája: alacsony fal, hogy a duzzogók feje kilátsszon
	solid("RoomWall", v3(0.8, 3.4, 13), 3.9, 1.7, -8.5, rgb(170, 150, 226))
	solid("RoomWall", v3(10, 3.4, 0.8), 15, 1.7, -2, rgb(170, 150, 226))
	solid("Bed", v3(14.6, 1.8, 7), 12.4, 0.9, -11.4, rgb(255, 246, 236))
	deco("Blanket", v3(14.8, 0.5, 3.6), 12.4, 1.75, -9.6, rgb(96, 150, 236), Enum.Material.Fabric)
	deco("Headboard", v3(15, 4, 0.5), 12.4, 2, -14.7, WOOD)
	for place = 1, 5 do
		Shapes.egg(model, "Pillow", v3(2.8, 1, 2), at(3.15 + place * 3.05, 2.1, -13.6), WHITE)
	end
	-- Ajtókeret a táblával. Az ajtó egy babakapu, hogy a duzzogó szülő kilátsszon mögüle; csak látvány, nem állja el az utat
	for _, px in { 4.2, 10 } do
		deco("DoorPost", v3(0.6, 7.4, 0.9), px, 3.7, -2, WHITE)
	end
	deco("DoorTop", v3(6.6, 0.6, 0.9), 7.1, 7.6, -2, WHITE)
	local door = deco("Door", v3(5.2, 3, 0.4), 7.1, 1.7, -2, rgb(255, 120, 110))
	local doorShut = door.CFrame
	local doorOpen = frame * CFrame.new(4.5, 1.7, -4.8) * CFrame.Angles(0, math.rad(90), 0)
	local plate = deco("GroundedSign", v3(6.6, 1.9, 0.4), 7.1, 9, -2, rgb(226, 40, 52), nil, FRONT)
	local plateText = write(plate, "", 40, WHITE)

	-- Az apró díszek külön mappában vannak: csak akkor készülnek el, ha valaki beköltözik, árnyékot nem
	-- vetnek, és telefonon a távoli házakét a játékos gépe elrejti (Detail.client).
	local detail = nil
	local kit = {
		deco = function(name, size, px, py, pz, color, material, rotation)
			return deco(name, size, px, py, pz, color, material, rotation, detail)
		end,
		egg = function(name, size, px, py, pz, color, material, rotation)
			local part = Shapes.egg(detail, name, size, at(px, py, pz), color, material)
			part.CFrame = frame * CFrame.new(px, py, pz) * (rotation or CFrame.new(0, 0, 0))
			return part
		end,
		rod = function(name, axis, length, diameter, px, py, pz, color, material)
			return Shapes.rod(detail, name, axis, length, diameter, at(px, py, pz), color, material)
		end,
	}
	model:SetAttribute("Center", frame.Position)
	function home.furnish()
		if detail then
			return
		end
		detail = Instance.new("Folder")
		detail.Name = "Detail"
		Decor.house(kit, paint)
		for _, part in detail:GetDescendants() do
			if part:IsA("BasePart") then
				part.CastShadow = false
			end
		end
		detail.Parent = model
	end

	-- Előkert: ösvény, kerítés, postaláda, kezdőhely
	deco("Path", v3(7, 0.16, 18), 0, 0.04, 24, rgb(240, 222, 190))
	for _, side in { -1, 1 } do
		for post = 0, 6 do
			deco("Picket", v3(0.9, 2.4, 0.3), side * (5 + post * 2.5), 1.2, 30.4, WHITE)
		end
		deco("Rail", v3(16, 0.4, 0.2), side * 12.5, 1.4, 30.3, WHITE)
	end
	deco("MailPost", v3(0.4, 2.6, 0.4), 4.8, 1.3, 32, WOOD)
	deco("Mailbox", v3(1.4, 1.2, 2), 4.8, 3, 32, paint.roof)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = v3(5, 0.2, 5)
	spawn.Transparency = 1
	spawn.CFrame = frame * CFrame.new(0, 0.1, 21)
	spawn.Parent = model
	home.spawn = spawn
	home.start = frame * CFrame.new(0, 3.5, 21)

	-- Fények csak este égnek
	home.lights = {}
	for _, spot in { v3(-11, 7.5, -3), v3(11, 7.5, 4) } do
		local bulb = Shapes.egg(model, "Bulb", v3(1.2, 1.2, 1.2), frame * spot, rgb(255, 236, 180), NEON)
		local light = Instance.new("PointLight")
		light.Color = rgb(255, 214, 150)
		light.Range = 26
		light.Brightness = 1.1
		light.Enabled = false
		light.Parent = bulb
		table.insert(home.lights, light)
	end

	-- Helyek: stand = ide sétál; pose = itt csinálja (a talp helye); face = merre néz
	local function spot(sx, sz, px, py, pz, fx, fz)
		return { stand = at(sx, 0, sz), pose = CFrame.lookAt(at(px, py, pz), at(px + fx, py, pz + fz)) }
	end
	home.spots = {
		couch = spot(-8, 11.8, -7.9, 1.8, 5, 0.2, 1),
		counter = spot(-12, -9.4, -12, 0.1, -10.6, 0, -1),
		wall = spot(16.4, 6, 17.4, 0.1, 6, 1, 0),
		beanbag = spot(-13, 11.8, -14, 1.5, 5, -1, 0),
		hall = spot(0, 7, 0, 0.1, 7, 0, 1),
		boombox = spot(13, 6.5, 13, 0.1, 4.5, 0, 1),
		garden = spot(-13, 22, -13, 0, 22, 0.4, 1),
		lawn = spot(8.5, 25, 8.5, 0, 25, -0.4, 1),
		fridge = spot(-17.4, -8.8, -17.6, 0.1, -10.2, 0, -1),
		stage = spot(0, 11, 0, 0.1, 11, 0, 1),
		yard = spot(8, 20.5, 8, 0, 20.5, -0.5, 1),
		track = spot(-11.5, 23, -11.5, 0, 23, 0, 1),
		street = spot(0, 26, 0, 0, 26, 0, 1),
	}
	home.bedStand = at(7.2, 0, -5)
	home.beds = {}
	home.sulks = {}
	home.party = {}
	for place = 1, 5 do
		local px = 3.15 + place * 3.05
		-- Háton fekve, fejjel a párna felé
		home.beds[place] = frame * CFrame.new(px, 2.8, -10.6) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.pi, 0)
		home.sulks[place] = CFrame.lookAt(at(px, 1.9, -10), at(px, 1.9, 0))
		home.party[place] = CFrame.lookAt(at(-11.4 + place * 3.8, 0, 17.6 + place % 2 * 1.6), at(-11.4 + place * 3.8, 0, 32))
	end

	function home.contains(position: Vector3): boolean
		local offset = position - frame.Position
		return math.abs(offset.X) < 25 and math.abs(offset.Z) < 34
	end

	function home.setDoor(shut: boolean)
		door.CFrame = if shut then doorShut else doorOpen
		plate.Transparency = if shut then 0 else 1
		plateText.Text = if shut then "GROUNDED" else ""
	end

	-- Még egy firka a falra
	function home.scribble()
		if #home.scribbles >= 14 then
			return
		end
		local line = deco("Scribble", v3(0.12, 0.35, 1.5 + math.random() * 2.4), 19.72, 2.2 + math.random() * 3.6, 2 + math.random() * 8, CRAYONS[math.random(#CRAYONS)], nil, CFrame.Angles(math.random() * math.pi, 0, 0))
		table.insert(home.scribbles, line)
	end
	function home.splat()
		if #home.splats >= 10 then
			return
		end
		local size = 1 + math.random() * 1.6
		local mud = Shapes.rod(model, "Mud", "y", 0.12, size, at(math.random() * 8 - 4, 0.2, 4 + math.random() * 7), rgb(126, 84, 54))
		table.insert(home.splats, mud)
	end
	-- WC-papír csík keresztül-kasul a szobán
	function home.wrap()
		if #home.papers >= 12 then
			return
		end
		local strip = deco("Paper", v3(6 + math.random() * 7, 0.08, 0.9), math.random() * 24 - 12, 1 + math.random() * 5, math.random() * 14 - 3, WHITE, nil, CFrame.Angles(0, math.random() * math.pi, (math.random() - 0.5) * 0.8))
		table.insert(home.papers, strip)
	end
	function home.clean()
		for _, list in { home.scribbles, home.splats, home.papers } do
			for index = #list, 1, -1 do
				list[index]:Destroy()
				list[index] = nil
			end
		end
	end

	-- A ház szintjei: minden szint hozzátesz valamit az udvarhoz
	local extras = Instance.new("Folder")
	extras.Name = "Extras"
	extras.Parent = model
	local function egg(name, size, px, py, pz, color, material)
		return Shapes.egg(extras, name, size, at(px, py, pz), color, material)
	end
	local stages = {
		function() -- virágok
			for _, side in { -1, 1 } do
				deco("Planter", v3(13, 1, 1.6), side * 13.5, 0.5, 16.6, WOOD, nil, nil, extras)
				for flower = 0, 5 do
					deco("Stem", v3(0.2, 1.4, 0.2), side * (8.2 + flower * 2.1), 1.6, 16.6, rgb(70, 160, 80), nil, nil, extras)
					egg("Flower", v3(1.1, 1.1, 1.1), side * (8.2 + flower * 2.1), 2.5, 16.6, CRAYONS[flower % #CRAYONS + 1])
				end
			end
		end,
		function() -- medence flamingóval
			deco("PoolRim", v3(8.6, 0.7, 7), 15, 0.35, 23, WHITE, nil, nil, extras)
			deco("Pool", v3(7.4, 0.2, 5.8), 15, 0.75, 23, rgb(80, 200, 250), NEON, nil, extras)
			egg("Flamingo", v3(2.6, 1.2, 2), 15.5, 1.3, 23, rgb(255, 130, 180))
			egg("Flamingo", v3(0.6, 2.6, 0.6), 14.5, 2.4, 23, rgb(255, 130, 180))
			egg("Flamingo", v3(1, 0.9, 0.9), 14.3, 3.7, 23, rgb(255, 130, 180))
		end,
		function() -- lufik a tetőn
			for balloon = 0, 6 do
				local px, py = -18 + balloon * 1.4, 20 + (balloon * 7 % 4)
				deco("String", v3(0.1, 8, 0.1), px, py - 5, -14, WHITE, nil, nil, extras)
				egg("Balloon", v3(2.4, 2.9, 2.4), px, py, -14, CRAYONS[balloon % #CRAYONS + 1])
			end
		end,
		function() -- szivárványkapu
			for ring = 0, 4 do
				for piece = 0, 12 do
					local angle = math.pi * piece / 12
					local radius = 8.4 - ring * 0.6
					deco("Rainbow", v3(0.6, 2.4 - ring * 0.12, 0.6), math.cos(angle) * radius, math.sin(angle) * radius + 0.4, 30.4, CRAYONS[ring + 1], nil, CFrame.Angles(0, 0, angle), extras)
				end
			end
		end,
		function() -- arany korona a házon
			deco("Crown", v3(9, 2.4, 1.6), 0, 21, -15, rgb(255, 206, 60), nil, nil, extras)
			for spike = -2, 2 do
				deco("CrownSpike", v3(1.6, 1.6, 1.6), spike * 2, 22.4, -15, rgb(255, 206, 60), nil, CFrame.Angles(0, 0, math.rad(45)), extras)
				egg("Jewel", v3(0.9, 0.9, 0.9), spike * 2, 21, -14.1, CRAYONS[spike + 3], NEON)
			end
		end,
	}
	function home.setLevel(level: number)
		if level == home.level then
			return
		end
		home.level = level
		for _, child in extras:GetChildren() do
			child:Destroy()
		end
		for stage = 1, math.min(level, #stages) do
			stages[stage]()
		end
	end

	home.setDoor(false)
	home.setLevel(0)
	return home
end

function Map.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Map"
	Shapes.box(folder, "Ground", v3(400, 2, 400), v3(0, -1, 0), rgb(116, 200, 96), GRASS)
	Shapes.deco(folder, "Road", v3(400, 0.1, 11), v3(0, 0.03, 0), rgb(98, 98, 120), Enum.Material.Asphalt)
	for _, side in { -1, 1 } do
		Shapes.deco(folder, "Sidewalk", v3(400, 0.2, 3.4), v3(0, 0.05, side * 7.2), rgb(228, 222, 214))
	end
	for stripe = -14, 14 do
		Shapes.deco(folder, "Stripe", v3(3.4, 0.1, 0.5), v3(stripe * 7, 0.05, 0), WHITE)
	end
	local homes = {}
	for index = 1, 6 do
		local north = index <= 3
		homes[index] = buildHome(folder, index, ((index - 1) % 3 - 1) * 50, if north then -42 else 42, if north then 0 else math.pi)
	end
	local lights = Decor.street(folder)
	-- Fák, dombok a háttérben; láthatatlan fal a pálya szélén
	for _, x in { -76, -25, 25, 76 } do
		tree(folder, x, -30, 1)
		tree(folder, x, 30, 0.9)
		tree(folder, x + 5, -70, 1.4)
		tree(folder, x - 5, 70, 1.4)
	end
	for hill = 0, 11 do
		local angle = hill / 12 * math.pi * 2
		Shapes.egg(folder, "Hill", v3(90, 40 + hill % 3 * 14, 90), v3(math.cos(angle) * 165, -4, math.sin(angle) * 165), rgb(146 + hill % 2 * 14, 222, 128))
	end
	for _, side in { -1, 1 } do
		Shapes.hull(folder, "Edge", v3(2, 40, 170), v3(side * 81, 20, 0))
		Shapes.hull(folder, "Edge", v3(170, 40, 2), v3(0, 20, side * 78))
	end
	local actors = Instance.new("Folder")
	actors.Name = "Actors"
	actors.Parent = folder
	folder.Parent = parent
	return { folder = folder, homes = homes, actors = actors, lights = lights }
end

return Map
