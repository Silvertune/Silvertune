--!nonstrict
-- Díszítés: bútorrészletek, minták, növények, utcakép. Minden csak látvány, senki nem akad el benne.
-- A kit a Map helyi segédfüggvényeit adja: deco, egg, rod (a ház saját koordinátáiban), at.

local Shapes = require(script.Parent:WaitForChild("Shapes"))

local Decor = {}

local rgb = Color3.fromRGB
local v3 = Vector3.new
local WHITE = rgb(255, 255, 255)
local CREAM = rgb(255, 246, 226)
local INK = rgb(52, 44, 66)
local WOOD = rgb(206, 150, 94)
local DARK_WOOD = rgb(152, 102, 66)
local METAL = rgb(206, 212, 224)
local GOLD = rgb(255, 206, 72)
local LEAF = rgb(84, 178, 88)
local CRAYONS = { rgb(236, 74, 84), rgb(66, 136, 240), rgb(74, 186, 104), rgb(255, 176, 56), rgb(172, 96, 222) }
local FABRIC = Enum.Material.Fabric
local NEON = Enum.Material.Neon

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function potted(kit, x: number, z: number, size: number)
	kit.rod("Pot", "y", 1.5 * size, 1.7 * size, x, 0.8 * size, z, rgb(226, 122, 84))
	kit.rod("PotRim", "y", 0.35 * size, 2 * size, x, 1.5 * size, z, rgb(240, 146, 104))
	for leaf = 0, 4 do
		local angle = leaf * 72
		kit.egg("Leaf", v3(0.9, 3, 0.5) * size, x + math.sin(math.rad(angle)) * 0.6 * size, 2.9 * size, z + math.cos(math.rad(angle)) * 0.6 * size, if leaf % 2 == 0 then LEAF else rgb(112, 204, 104), nil, turn(24, angle, 0))
	end
end

local function picture(kit, x: number, y: number, z: number, wide: number, tall: number, color: Color3, facing: string)
	local side = facing == "side"
	local function plate(name, w, h, depth, dy, plateColor)
		kit.deco(name, if side then v3(0.24, h, w) else v3(w, h, 0.24), if side then x + depth else x, y + dy, if side then z else z + depth, plateColor)
	end
	local step = if side and x > 0 then -0.08 else 0.08
	plate("Frame", wide + 0.5, tall + 0.5, 0, 0, WOOD)
	plate("Picture", wide, tall, step, 0, color)
	plate("PictureHill", wide, tall * 0.35, step * 2, -tall * 0.32, LEAF)
end

function Decor.house(kit, paint)
	local deco, egg, rod = kit.deco, kit.egg, kit.rod
	local light = paint.wall:Lerp(WHITE, 0.32)
	local deep = paint.wall:Lerp(paint.roof, 0.35)

	-- Csíkos tapéta, szegély, sötétebb lábazat
	for stripe = 0, 9 do
		deco("Stripe", v3(1.9, 10.4, 0.1), -18 + stripe * 4, 5.4, -14.98, light)
	end
	for _, side in { -1, 1 } do
		for stripe = 0, 7 do
			deco("Stripe", v3(0.1, 7.6, 1.8), side * 19.97, 4, -12.6 + stripe * 3.8, light)
		end
		deco("Baseboard", v3(0.3, 0.8, 30), side * 19.85, 0.5, 0, WHITE)
		deco("Footing", v3(1.5, 1.1, 31.6), side * 20.5, 0.55, 0, deep)
		deco("FrontFooting", v3(14.2, 0.7, 1.4), side * 13.5, 0.35, 15, deep)
		-- Ablak a ház külső oldalán, virágládával
		deco("OutFrame", v3(0.3, 4, 6), side * 21.05, 4.6, 2, WHITE)
		deco("OutGlass", v3(0.4, 3.3, 2.4), side * 21.06, 4.6, 0.6, rgb(176, 226, 255), Enum.Material.Glass)
		deco("OutGlass", v3(0.4, 3.3, 2.4), side * 21.06, 4.6, 3.4, rgb(176, 226, 255), Enum.Material.Glass)
		deco("OutBox", v3(1.2, 0.9, 6), side * 21.6, 2.3, 2, WOOD)
		for flower = 0, 3 do
			egg("OutFlower", v3(1.2, 1.1, 1.2), side * 21.6, 3, 0.1 + flower * 1.3, CRAYONS[flower + 1])
		end
		-- Bokrok a falak tövében
		for bush = 0, 2 do
			egg("Bush", v3(3.6, 2.8 + bush % 2, 3.8), side * 22.4, 1, -12 + bush * 3.4, if bush % 2 == 0 then LEAF else rgb(108, 200, 100))
		end
		-- Cserepek: világosabb és sötétebb sorok a tetőn
		for row = 0, 4 do
			local far = 2.6 + row * 4.4
			deco("Tiles", v3(2.2, 0.3, 7.3), side * far, 19.35 - far * 0.39, -14.5, paint.roof:Lerp(WHITE, 0.18), nil, turn(0, 0, -21.3 * side))
		end
		deco("RoofTrim", v3(23.6, 0.7, 0.5), side * 10.9, 14.6, -10.9, WHITE, nil, turn(0, 0, -21.3 * side))
	end
	deco("Baseboard", v3(40, 0.8, 0.3), 0, 0.5, -14.85, WHITE)
	rod("AtticRing", "z", 0.3, 3, 0, 17, -14.9, WHITE)
	rod("AtticGlass", "z", 0.4, 2.3, 0, 17, -14.88, rgb(176, 226, 255))
	deco("ChimneyCap", v3(3.4, 0.8, 3.4), 13, 21.2, -16, rgb(236, 226, 214))
	for puff = 0, 2 do
		egg("Smoke", v3(1.8, 1.5, 1.8) * (1 + puff * 0.35), 13 + puff * 0.9, 23.2 + puff * 2.1, -16, WHITE)
	end
	-- Névtábla kerete
	deco("BoardFrame", v3(17.8, 4.4, 0.4), 0, 12.6, -14.75, WHITE)
	for _, side in { -1, 1 } do
		egg("BoardStar", v3(1.1, 1.1, 0.5), side * 8.7, 12.6, -14.3, GOLD)
	end
	-- Függöny a hátsó ablakon
	rod("CurtainRod", "x", 8.4, 0.25, 0, 10, -14.5, DARK_WOOD)
	for _, side in { -1, 1 } do
		for fold = 0, 2 do
			egg("Curtain", v3(0.8, 5, 0.6), side * (2.5 + fold * 0.55), 7.6, -14.55, paint.roof:Lerp(WHITE, 0.15 + fold % 2 * 0.2), FABRIC)
		end
	end

	-- Konyha: kockás padló, szekrényajtók, tűzhely, mosogató, polc
	for tile = 0, 14 do
		deco("Tile", v3(2.5, 0.05, 2.4), -18 + (tile % 5) * 2.8 + (tile // 5 % 2) * 1.2, 0.2, -10.6 + tile // 5 * 2.9, rgb(168, 216, 230))
	end
	for door = 0, 3 do
		if door ~= 1 then
			deco("Cabinet", v3(2.5, 2.2, 0.15), -14.5 + door * 3, 1.5, -12.06, rgb(255, 224, 190))
			egg("Knob", v3(0.3, 0.3, 0.3), -13.6 + door * 3, 2.1, -11.92, GOLD)
		end
	end
	deco("Oven", v3(2.7, 2.6, 0.2), -11.5, 1.5, -12.06, METAL)
	deco("OvenWindow", v3(1.9, 1.1, 0.2), -11.5, 1.3, -11.95, rgb(255, 170, 80), NEON)
	rod("OvenHandle", "x", 2, 0.2, -11.5, 2.3, -11.8, INK)
	deco("Sink", v3(2, 0.1, 1.5), -5.8, 3.28, -13.3, METAL)
	rod("Tap", "y", 1.2, 0.25, -5.8, 3.9, -14.2, METAL)
	rod("Tap", "z", 0.9, 0.25, -5.8, 4.4, -13.8, METAL)
	deco("Shelf", v3(9, 0.3, 1.4), -11, 7.2, -14.3, WOOD)
	for cup = 0, 5 do
		rod("Cup", "y", 0.9, 0.8, -14.5 + cup * 1.4, 7.8, -14.2, CRAYONS[cup % #CRAYONS + 1])
	end
	rod("FridgeHandle", "y", 1.6, 0.22, -16.8, 5.8, -11.75, METAL)
	rod("FridgeHandle", "y", 1.6, 0.22, -16.8, 3.4, -11.75, METAL)
	for magnet = 0, 3 do
		deco("Magnet", v3(0.4, 0.4, 0.1), -18.9 + magnet % 2 * 0.8, 5.2 + magnet // 2 * 0.8, -11.86, CRAYONS[magnet + 1])
	end

	-- Nappali: kerek szőnyeg, kanapépárnák, könyvespolc, állólámpa, tévé
	for ring = 0, 2 do
		rod("RugRing", "y", 0.08 + ring * 0.05, 9.4 - ring * 2.6, -13.6, 0.2, 5, ({ rgb(255, 250, 236), rgb(96, 190, 186), rgb(255, 214, 120) })[ring + 1], FABRIC)
	end
	for seat = -1, 1 do
		egg("Cushion", v3(3.3, 0.9, 2.9), -7.9, 1.75, 5 + seat * 2.7, rgb(255, 126, 112), FABRIC)
		egg("BackCushion", v3(1.4, 2.6, 2.8), -6.3, 3, 5 + seat * 2.7, rgb(255, 126, 112), FABRIC)
	end
	rod("CouchTop", "z", 9.4, 1.5, -5.6, 3.8, 5, rgb(224, 84, 80), FABRIC)
	for _, side in { -1, 1 } do
		rod("ArmTop", "x", 4, 1.4, -7.6, 2.7, 5 + side * 4.7, rgb(224, 84, 80), FABRIC)
		egg("ThrowPillow", v3(0.8, 1.7, 1.7), -7, 2.6, 5 + side * 3.4, if side == 1 then GOLD else rgb(110, 206, 226), FABRIC, turn(0, 0, -16))
	end
	for drawer = -1, 1 do
		deco("Drawer", v3(0.15, 1, 2), -17.96, 0.8, 5 + drawer * 2.25, CREAM)
		egg("Knob", v3(0.25, 0.25, 0.25), -17.85, 0.9, 5 + drawer * 2.25, GOLD)
	end
	-- A képernyőn rajzfilm megy
	deco("ScreenGrass", v3(0.2, 1, 6.8), -19.05, 2.7, 5, rgb(120, 220, 110), NEON)
	egg("ScreenSun", v3(0.2, 1.3, 1.3), -19, 4.9, 3.2, GOLD, NEON)
	egg("ScreenHero", v3(0.2, 1.7, 1.5), -18.98, 3.6, 6, rgb(255, 120, 150), NEON)
	for _, side in { -1, 1 } do
		egg("ScreenEye", v3(0.2, 0.4, 0.3), -18.9, 3.9, 6 + side * 0.3, INK)
	end
	deco("Bookcase", v3(1.4, 5.6, 5), -19.2, 2.9, -3, DARK_WOOD)
	for shelf = 0, 2 do
		deco("ShelfGap", v3(1.3, 1.4, 4.4), -19, 1.2 + shelf * 1.7, -3, rgb(110, 72, 48))
		for book = 0, 6 do
			deco("Book", v3(0.9, 0.9 + (book * 3 + shelf) % 4 * 0.12, 0.42), -18.75, 1 + shelf * 1.7, -4.8 + book * 0.56, CRAYONS[(book + shelf * 2) % #CRAYONS + 1])
		end
	end
	rod("LampFoot", "y", 0.2, 1.8, -18.6, 0.3, 11.6, INK)
	rod("LampPole", "y", 5.4, 0.25, -18.6, 2.9, 11.6, INK)
	rod("LampShade", "y", 1.6, 2.4, -18.6, 6, 11.6, rgb(255, 226, 150), NEON)

	-- Rajzolós sarok: képkeret a falon, kréták, játékok
	for _, edge in { -1, 1 } do
		deco("CanvasFrame", v3(0.4, 0.4, 11.8), 19.8, 4 + edge * 2.9, 6, WOOD)
		deco("CanvasFrame", v3(0.4, 6.2, 0.4), 19.8, 4, 6 + edge * 5.7, WOOD)
	end
	deco("CrayonTray", v3(0.8, 0.25, 6), 19.5, 1, 6, WOOD)
	for crayon = 1, 5 do
		rod("CrayonStick", "z", 0.9, 0.22, 19.4, 1.25, 3 + crayon, CRAYONS[crayon])
	end
	for block = 0, 4 do
		deco("ToyBlock", v3(1, 1, 1), 17.6 + block % 2 * 1.05, 0.65 + (if block == 4 then 1 else 0), 11 + block // 2 % 2 * 1.1, CRAYONS[block + 1], nil, turn(0, block * 9, 0))
	end
	egg("Ball", v3(1.7, 1.7, 1.7), 8, 1, 12.6, rgb(236, 74, 84))
	rod("BallStripe", "x", 0.35, 1.76, 8, 1, 12.6, WHITE)
	rod("BoomboxHandle", "x", 3, 0.25, 15, 2.7, 0, METAL)
	for _, side in { -1, 1 } do
		rod("SpeakerRing", "z", 0.25, 1.9, 15 + side * 1.1, 1.1, 0.8, METAL)
		rod("SpeakerDot", "z", 0.4, 0.6, 15 + side * 1.1, 1.1, 0.9, INK)
	end

	-- Hálószoba: foltvarrott takaró, éjjeliszekrény, kép, szőnyeg
	for patch = 0, 7 do
		deco("Patch", v3(1.7, 0.1, 1.6), 6 + patch % 8 * 1.8, 2.03, -9.6 + (patch % 2 - 0.5) * 1.6, CRAYONS[patch % #CRAYONS + 1]:Lerp(WHITE, 0.45), FABRIC)
	end
	for _, px in { 5.4, 12.4, 19.4 } do
		egg("BedKnob", v3(0.9, 0.9, 0.9), px, 4.3, -14.6, GOLD)
	end
	egg("BedRug", v3(8, 0.3, 3.4), 14, 0.2, -5, rgb(255, 176, 200), FABRIC)
	picture(kit, 10, 7.6, -14.8, 3.4, 2.4, rgb(150, 214, 255), "back")
	picture(kit, 15, 7.9, -14.8, 2.4, 3, rgb(255, 206, 150), "back")
	picture(kit, 19.7, 5.4, -8, 3.4, 2.6, rgb(206, 186, 250), "side")
	deco("WallTrim", v3(10.2, 0.35, 1.1), 15, 3.5, -2, WHITE)
	deco("WallTrim", v3(1.1, 0.35, 13), 3.9, 3.5, -8.5, WHITE)

	potted(kit, 2, -13.4, 1.1)
	potted(kit, -3.2, 13, 0.9)
	potted(kit, 18.4, 13.2, 1)

	-- Kert: lapos kövek, lábtörlő, virágok a fűben, hegyes kerítés
	for stone = 0, 4 do
		rod("Stone", "y", 0.1, 3 + stone % 2 * 0.5, (stone % 2 - 0.5) * 2, 0.16, 17.6 + stone * 3, rgb(222, 202, 168))
	end
	deco("Doormat", v3(6, 0.12, 2.2), 0, 0.2, 14.8, paint.roof, FABRIC)
	for flower = 0, 13 do
		local px = (if flower % 2 == 0 then 1 else -1) * (5.6 + flower * 5 % 12)
		local pz = 19 + flower * 7 % 9
		egg("Petals", v3(0.8, 0.25, 0.8), px, 0.55, pz, if flower % 3 == 0 then WHITE else CRAYONS[flower % #CRAYONS + 1]:Lerp(WHITE, 0.3))
		egg("Pollen", v3(0.35, 0.3, 0.35), px, 0.64, pz, GOLD)
		egg("Tuft", v3(0.9, 0.7, 0.9), px + 0.7, 0.2, pz + 0.5, LEAF)
	end
	for _, side in { -1, 1 } do
		for post = 0, 6 do
			deco("PicketTip", v3(0.64, 0.64, 0.28), side * (5 + post * 2.5), 2.4, 30.4, WHITE, nil, turn(0, 0, 45))
		end
	end
	rod("MailTop", "z", 2, 1.4, 4.8, 3.6, 32, paint.roof)
	deco("MailFlag", v3(0.12, 1, 0.5), 5.6, 4, 31.6, GOLD)
end

local function cloud(folder, x: number, y: number, z: number, size: number)
	for puff = -2, 2 do
		local part = Shapes.egg(folder, "Cloud", v3(16, 9 - math.abs(puff) * 1.8, 11) * size, v3(x + puff * 7 * size, y + (2 - math.abs(puff)) * 1.2 * size, z), WHITE)
		part.CastShadow = false
	end
end

local function car(folder, x: number, z: number, color: Color3)
	Shapes.hull(folder, "CarHull", v3(11, 5, 4.6), v3(x, 2.5, z))
	Shapes.egg(folder, "CarBody", v3(12, 3.6, 5), v3(x, 1.9, z), color)
	Shapes.egg(folder, "CarTop", v3(7, 4.2, 4.4), v3(x - 0.4, 3.4, z), rgb(186, 230, 250), Enum.Material.Glass)
	Shapes.egg(folder, "CarRoof", v3(6, 1.4, 4), v3(x - 0.4, 5, z), color)
	for _, dx in { -3.4, 3.4 } do
		for _, dz in { -2.2, 2.2 } do
			Shapes.rod(folder, "Wheel", "z", 0.8, 2.2, v3(x + dx, 1.1, z + dz), INK)
			Shapes.rod(folder, "Hub", "z", 0.9, 1, v3(x + dx, 1.1, z + dz), METAL)
		end
	end
	for _, dz in { -1.4, 1.4 } do
		Shapes.egg(folder, "Headlight", v3(0.6, 0.9, 0.9), v3(x + 5.7, 2.1, z + dz), rgb(255, 244, 190), NEON)
	end
end

-- Az utca közös részei; a visszaadott lámpák csak este világítanak
function Decor.street(folder)
	local lights = {}
	for _, side in { -1, 1 } do
		for _, x in { -52, -2, 48 } do
			local px, pz = x - 21 * side, side * 7.6
			Shapes.rod(folder, "StreetFoot", "y", 0.8, 1.4, v3(px, 0.4, pz), INK)
			Shapes.rod(folder, "StreetPole", "y", 11, 0.5, v3(px, 5.5, pz), INK)
			Shapes.rod(folder, "StreetCap", "y", 0.5, 2.4, v3(px, 12.6, pz), INK)
			local bulb = Shapes.egg(folder, "StreetBulb", v3(1.9, 2, 1.9), v3(px, 11.6, pz), rgb(255, 236, 180), NEON)
			local light = Instance.new("PointLight")
			light.Color = rgb(255, 214, 150)
			light.Range = 30
			light.Brightness = 1.2
			light.Enabled = false
			light.Parent = bulb
			table.insert(lights, light)
		end
		Shapes.deco(folder, "Curb", v3(400, 0.5, 0.5), v3(0, 0.1, side * 5.6), rgb(250, 246, 238))
	end
	for slab = -14, 14 do
		for _, side in { -1, 1 } do
			Shapes.deco(folder, "Slab", v3(0.14, 0.05, 3.2), v3(slab * 6, 0.17, side * 7.3), rgb(196, 188, 184))
		end
	end
	for _, x in { -50, 0, 50 } do
		for bar = -3, 3 do
			Shapes.deco(folder, "Crossing", v3(5, 0.1, 0.8), v3(x, 0.07, bar * 1.5), WHITE)
		end
	end
	car(folder, 24, -2.9, rgb(255, 196, 60))
	car(folder, -27, 2.9, rgb(96, 190, 226))
	for index = 0, 8 do
		local angle = index / 9 * math.pi * 2
		cloud(folder, math.cos(angle) * 150, 66 + index * 5 % 24, math.sin(angle) * 150, 1.2 + index % 3 * 0.4)
	end
	return lights
end

return Decor
