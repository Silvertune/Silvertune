--!nonstrict
-- A hörcsög teste: gömbölyű darabok, amiket minden képkockában a helyükre teszünk.
-- Az adatok 1 stud magas hörcsögre szólnak; a talpa a (0, 0, 0), és -Z felé néz.

local Shapes = require(script.Parent:WaitForChild("Shapes"))

local Rig = {}

local rgb = Color3.fromRGB
local v = Vector3.new
local BLACK, WHITE = rgb(38, 30, 44), rgb(255, 255, 255)

-- fur: bunda, belly: has, patch: folt, skin: fül, orr, tappancs
Rig.Palettes = {
	classic = { fur = rgb(255, 178, 84), belly = rgb(255, 248, 232), patch = rgb(222, 128, 56), skin = rgb(255, 156, 170) },
	golden = { fur = rgb(255, 206, 40), belly = rgb(255, 244, 176), patch = rgb(232, 158, 12), skin = rgb(255, 176, 120), sparkle = rgb(255, 240, 150) },
	berry = { fur = rgb(255, 122, 150), belly = rgb(255, 238, 240), patch = rgb(232, 74, 112), skin = rgb(255, 176, 190), sparkle = rgb(255, 210, 220) },
	rainbow = { fur = rgb(255, 120, 120), belly = rgb(255, 255, 255), patch = rgb(120, 200, 255), skin = rgb(255, 170, 210), sparkle = rgb(255, 255, 255), rainbow = true },
	robot = { fur = rgb(164, 176, 196), belly = rgb(216, 226, 240), patch = rgb(92, 106, 134), skin = rgb(255, 150, 60), eye = rgb(60, 230, 255), metal = true },
	galaxy = { fur = rgb(74, 52, 142), belly = rgb(176, 146, 255), patch = rgb(42, 28, 92), skin = rgb(255, 120, 220), sparkle = rgb(190, 220, 255), stars = true },
}

local cf, turn = CFrame.new, CFrame.Angles

-- { név, méret, hely, szín, mozgás, kicsiben is kell-e, forgatás }
local PIECES = {
	{ "Body", v(0.92, 0.78, 0.84), v(0, 0.4, 0.03), "fur", nil, true },
	{ "Head", v(0.82, 0.6, 0.68), v(0, 0.7, -0.07), "fur", nil, true },
	{ "Belly", v(0.68, 0.64, 0.42), v(0, 0.36, -0.245), "belly", nil, true },
	{ "HipL", v(0.36, 0.42, 0.5), v(-0.3, 0.22, -0.06), "fur" },
	{ "HipR", v(0.36, 0.42, 0.5), v(0.3, 0.22, -0.06), "fur" },
	{ "Rump", v(0.5, 0.36, 0.3), v(0, 0.2, 0.31), "belly" },
	-- hátcsík: a fejétől a farkáig, két oldalt egy-egy pötty
	{ "StripeHead", v(0.2, 0.2, 0.56), v(0, 0.918, -0.03), "patch" },
	{ "StripeNeck", v(0.21, 0.46, 0.14), v(0, 0.75, 0.225), "patch", nil, nil, turn(0.35, 0, 0) },
	{ "StripeBack", v(0.23, 0.58, 0.14), v(0, 0.47, 0.395), "patch", nil, nil, turn(-0.08, 0, 0) },
	{ "SpotL", v(0.16, 0.24, 0.16), v(-0.29, 0.52, 0.27), "patch", nil, nil, turn(0, -0.7, 0.3) },
	{ "SpotR", v(0.16, 0.24, 0.16), v(0.29, 0.52, 0.27), "patch", nil, nil, turn(0, 0.7, -0.3) },
	-- fül
	{ "EarL", v(0.26, 0.28, 0.1), v(-0.3, 0.955, 0.02), "fur", nil, true, turn(0, 0.25, 0.35) },
	{ "EarR", v(0.26, 0.28, 0.1), v(0.3, 0.955, 0.02), "fur", nil, true, turn(0, -0.25, -0.35) },
	{ "InnerL", v(0.17, 0.19, 0.06), v(-0.3, 0.95, -0.022), "skin", nil, nil, turn(0, 0.25, 0.35) },
	{ "InnerR", v(0.17, 0.19, 0.06), v(0.3, 0.95, -0.022), "skin", nil, nil, turn(0, -0.25, -0.35) },
	-- üstök
	{ "TuftM", v(0.07, 0.2, 0.08), v(0, 1.03, -0.1), "fur", nil, nil, turn(-0.3, 0, 0) },
	{ "TuftL", v(0.06, 0.15, 0.07), v(-0.055, 1.01, -0.09), "fur", nil, nil, turn(-0.2, 0, 0.6) },
	{ "TuftR", v(0.06, 0.15, 0.07), v(0.055, 1.01, -0.09), "fur", nil, nil, turn(-0.2, 0, -0.6) },
	-- arc
	{ "CheekL", v(0.36, 0.31, 0.3), v(-0.2, 0.585, -0.27), "belly", "cheek" },
	{ "CheekR", v(0.36, 0.31, 0.3), v(0.2, 0.585, -0.27), "belly", "cheek" },
	{ "Muzzle", v(0.25, 0.18, 0.18), v(0, 0.65, -0.36), "belly" },
	{ "Nose", v(0.095, 0.065, 0.06), v(0, 0.7, -0.445), "skin", nil, true },
	{ "Shine", v(0.03, 0.018, 0.02), v(-0.015, 0.718, -0.468), "white" },
	{ "Mouth", v(0.16, 0.16, 0.08), v(0, 0.56, -0.39), "mouth", "mouth" },
	{ "Tongue", v(0.11, 0.07, 0.08), v(0, 0.53, -0.405), "tongue", "mouth" },
	{ "ToothL", v(0.042, 0.065, 0.025), v(-0.021, 0.6, -0.435), "white" },
	{ "ToothR", v(0.042, 0.065, 0.025), v(0.021, 0.6, -0.435), "white" },
	{ "EyeL", v(0.135, 0.17, 0.09), v(-0.2, 0.775, -0.335), "eye", "eye", true, turn(0, 0.42, 0) },
	{ "EyeR", v(0.135, 0.17, 0.09), v(0.2, 0.775, -0.335), "eye", "eye", true, turn(0, -0.42, 0) },
	{ "GlintL", v(0.055, 0.06, 0.025), v(-0.185, 0.812, -0.378), "white", "eye", nil, turn(0, 0.42, 0) },
	{ "GlintR", v(0.055, 0.06, 0.025), v(0.215, 0.812, -0.37), "white", "eye", nil, turn(0, -0.42, 0) },
	{ "SparkL", v(0.028, 0.03, 0.02), v(-0.222, 0.737, -0.368), "white", "eye", nil, turn(0, 0.42, 0) },
	{ "SparkR", v(0.028, 0.03, 0.02), v(0.18, 0.737, -0.383), "white", "eye", nil, turn(0, -0.42, 0) },
	{ "BrowL", v(0.09, 0.03, 0.03), v(-0.17, 0.895, -0.3), "patch", "brow", nil, turn(0, 0.4, 0.2) },
	{ "BrowR", v(0.09, 0.03, 0.03), v(0.17, 0.895, -0.3), "patch", "brow", nil, turn(0, -0.4, -0.2) },
	{ "BlushL", v(0.13, 0.08, 0.05), v(-0.285, 0.63, -0.375), "blush", "cheek", nil, turn(0, 0.65, 0) },
	{ "BlushR", v(0.13, 0.08, 0.05), v(0.285, 0.63, -0.375), "blush", "cheek", nil, turn(0, -0.65, 0) },
	{ "WhiskerL1", v(0.24, 0.009, 0.009), v(-0.43, 0.645, -0.37), "white", "cheek", nil, turn(0, 0.45, -0.18) },
	{ "WhiskerL2", v(0.24, 0.009, 0.009), v(-0.43, 0.59, -0.37), "white", "cheek", nil, turn(0, 0.45, 0.1) },
	{ "WhiskerR1", v(0.24, 0.009, 0.009), v(0.43, 0.645, -0.37), "white", "cheek", nil, turn(0, -0.45, 0.18) },
	{ "WhiskerR2", v(0.24, 0.009, 0.009), v(0.43, 0.59, -0.37), "white", "cheek", nil, turn(0, -0.45, -0.1) },
	-- kéz, láb, farok
	{ "ArmL", v(0.17, 0.27, 0.2), v(-0.31, 0.43, -0.32), "fur", "arm", nil, turn(0.5, 0, 0.35) },
	{ "ArmR", v(0.17, 0.27, 0.2), v(0.31, 0.43, -0.32), "fur", "arm", nil, turn(0.5, 0, -0.35) },
	{ "PawL", v(0.12, 0.1, 0.12), v(-0.245, 0.38, -0.44), "skin", "arm" },
	{ "PawR", v(0.12, 0.1, 0.12), v(0.245, 0.38, -0.44), "skin", "arm" },
	{ "FootL", v(0.21, 0.12, 0.32), v(-0.23, 0.058, -0.32), "skin", nil, true, turn(0, 0.2, 0) },
	{ "FootR", v(0.21, 0.12, 0.32), v(0.23, 0.058, -0.32), "skin", nil, true, turn(0, -0.2, 0) },
	{ "ToeL1", v(0.075, 0.08, 0.1), v(-0.325, 0.045, -0.45), "skin" },
	{ "ToeL2", v(0.08, 0.085, 0.11), v(-0.26, 0.048, -0.478), "skin" },
	{ "ToeL3", v(0.075, 0.08, 0.1), v(-0.195, 0.045, -0.465), "skin" },
	{ "ToeR1", v(0.075, 0.08, 0.1), v(0.325, 0.045, -0.45), "skin" },
	{ "ToeR2", v(0.08, 0.085, 0.11), v(0.26, 0.048, -0.478), "skin" },
	{ "ToeR3", v(0.075, 0.08, 0.1), v(0.195, 0.045, -0.465), "skin" },
	{ "Tail", v(0.15, 0.15, 0.17), v(0, 0.2, 0.46), "skin" },
}

-- A pont magasságában mekkora a test vízszintes sugara (díszek felrakásához).
local function onBody(angle: number, rise: number): Vector3
	local wide = math.sqrt(math.max(0.02, 1 - ((rise - 0.4) / 0.39) ^ 2))
	return v(math.sin(angle) * 0.46 * wide, rise, 0.03 + math.cos(angle) * 0.42 * wide)
end

-- Fajtánként egy-egy jellegzetes dísz.
local DRESS = {
	golden = function(add)
		local gold, jewel = rgb(255, 196, 30), rgb(255, 80, 120)
		for k = 0, 9 do
			local angle = k / 10 * math.pi * 2
			local x, z = math.sin(angle) * 0.17, math.cos(angle) * 0.17 - 0.04
			add("Crown", v(0.12, 0.09, 0.12), v(x, 1.0, z), gold)
			if k % 2 == 0 then
				add("CrownTip", v(0.075, 0.2, 0.075), v(x, 1.08, z), gold)
				add("CrownBall", v(0.055, 0.055, 0.055), v(x, 1.18, z), jewel, nil, Enum.Material.Neon)
			end
		end
	end,
	berry = function(add)
		local leaf = rgb(96, 204, 92)
		for k = 0, 5 do
			local angle = k / 6 * math.pi * 2
			add("Leaf", v(0.13, 0.05, 0.28), v(math.sin(angle) * 0.13, 0.995, math.cos(angle) * 0.13 - 0.03), leaf, nil, nil, turn(0, angle, 0) * turn(0.3, 0, 0))
		end
		add("Stem", v(0.05, 0.16, 0.05), v(0, 1.06, -0.03), rgb(70, 170, 80))
		for k = 0, 15 do
			local at = onBody((k * 2.4) % 4.4 - 2.2, 0.16 + k * 0.032)
			add("Seed", v(0.035, 0.055, 0.035), at, rgb(255, 236, 150))
		end
	end,
	robot = function(add)
		add("Antenna", v(0.025, 0.24, 0.025), v(0, 1.08, 0), rgb(92, 106, 134))
		add("Bulb", v(0.09, 0.09, 0.09), v(0, 1.21, 0), rgb(255, 90, 90), nil, Enum.Material.Neon)
		add("Panel", v(0.34, 0.24, 0.06), v(0, 0.36, -0.44), rgb(60, 72, 100))
		for k = -1, 1 do
			add("Light", v(0.06, 0.06, 0.04), v(k * 0.09, 0.36, -0.468), ({ rgb(90, 255, 150), rgb(255, 226, 90), rgb(255, 110, 130) })[k + 2], nil, Enum.Material.Neon)
			add("Bolt", v(0.06, 0.06, 0.06), onBody(k * 0.9, 0.62), rgb(92, 106, 134))
		end
	end,
	galaxy = function(add)
		for k = 1, 22 do
			local size = 0.028 + (k % 3) * 0.014
			add("Star", v(size, size, size), onBody((k * 2.4) % 4.8 - 2.4, 0.12 + k * 0.026), if k % 4 == 0 then rgb(255, 170, 240) else rgb(224, 244, 255), nil, Enum.Material.Neon)
		end
		-- gyűrű, mint a Szaturnuszé
		for k = 0, 27 do
			local angle = k / 28 * math.pi * 2
			add("Ring", v(0.16, 0.03, 0.09), v(math.sin(angle) * 0.68, 0.4 + math.sin(angle) * 0.14, math.cos(angle) * 0.68), rgb(255, 180, 240):Lerp(rgb(130, 210, 255), (1 + math.sin(angle)) / 2), nil, Enum.Material.Neon, turn(0, angle, 0))
		end
	end,
}

function Rig.new(species: string, parent: Instance, mini: boolean?)
	local palette = Rig.Palettes[species] or Rig.Palettes.classic
	local model = Instance.new("Model")
	model.Name = if mini then "Helper" else "Hamster"
	local rig = { model = model, palette = palette, pieces = {}, named = {} }
	local colors = { fur = palette.fur, belly = palette.belly, patch = palette.patch, skin = palette.skin, eye = palette.eye or BLACK, white = WHITE, mouth = rgb(120, 40, 60), tongue = rgb(255, 128, 146), blush = palette.skin:Lerp(palette.belly, 0.35) }
	local function add(name, size, offset, color, move, material, rotation, key)
		local part = Shapes.egg(model, name, size, offset, color, material)
		part.CastShadow = name == "Body" or name == "Head"
		table.insert(rig.pieces, { part = part, size = size, at = offset, move = move, side = if offset.X < 0 then -1 else 1, name = name, turn = rotation, fur = key == "fur" })
		rig.named[name] = part
		return part
	end
	for _, piece in PIECES do
		if piece[6] or not mini then
			local key = piece[4]
			local material = if palette.metal and (key == "fur" or key == "patch") then Enum.Material.Metal elseif palette.eye and key == "eye" then Enum.Material.Neon else nil
			add(piece[1], piece[2], piece[3], colors[key], piece[5], material, piece[7], key)
		end
	end
	if not mini and DRESS[species] then
		DRESS[species](add)
	end
	model.Parent = parent
	return rig
end

-- pose: { wide, tall, mouth, eyes, cheeks, wave, brow } - nyújtás, szájnyitás (0-1), szemnyitás (0-1), pofazacskó, karlengés; brow: szemöldök (-1 szomorú, 1 meglepett)
function Rig.pose(rig, base: CFrame, height: number, pose)
	local wide, tall = pose.wide, pose.tall
	for _, piece in rig.pieces do
		local size, at = piece.size, piece.at
		local move = piece.move
		if move == "mouth" then
			size = v(size.X * (0.7 + 0.7 * pose.mouth), size.Y * (0.25 + 1.2 * pose.mouth), size.Z)
			at = v(at.X, at.Y - 0.05 * pose.mouth, at.Z)
		elseif move == "eye" then
			size = v(size.X, math.max(0.012, size.Y * pose.eyes), size.Z)
			at = v(at.X, 0.77 + (at.Y - 0.77) * pose.eyes, at.Z)
		elseif move == "brow" then
			at = v(at.X, at.Y + pose.brow * 0.03, at.Z)
		elseif move == "cheek" then
			size = size * (1 + 0.35 * pose.cheeks)
			at = v(at.X * (1 + 0.15 * pose.cheeks), at.Y, at.Z)
		elseif move == "arm" then
			at = v(at.X, at.Y + pose.wave * (if piece.side < 0 then 1 else -1) * 0.05 + math.abs(pose.wave) * 0.03, at.Z)
		end
		piece.part.Size = v(size.X * wide, size.Y * tall, size.Z * wide) * height
		local frame = base * CFrame.new(at.X * wide * height, at.Y * tall * height, at.Z * wide * height)
		piece.part.CFrame = if piece.turn then frame * piece.turn else frame
	end
end

-- Szivárvány bunda: minden szőrös darab kicsit más színt kap, és a színek lassan körbejárnak.
function Rig.rainbow(rig, time: number)
	for _, piece in rig.pieces do
		if piece.fur then
			piece.part.Color = Color3.fromHSV((time * 0.1 + piece.at.Y * 0.45 + piece.at.X * 0.25) % 1, 0.48, 1)
		end
	end
end

return Rig
