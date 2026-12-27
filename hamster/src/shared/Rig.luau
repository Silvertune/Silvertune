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
	classic = { fur = rgb(246, 176, 92), belly = rgb(255, 246, 226), patch = rgb(206, 124, 58), skin = rgb(255, 158, 168) },
	golden = { fur = rgb(255, 206, 40), belly = rgb(255, 244, 176), patch = rgb(232, 158, 12), skin = rgb(255, 176, 120), sparkle = rgb(255, 240, 150) },
	berry = { fur = rgb(255, 122, 150), belly = rgb(255, 238, 240), patch = rgb(104, 196, 92), skin = rgb(255, 88, 120), sparkle = rgb(255, 210, 220) },
	rainbow = { fur = rgb(255, 120, 120), belly = rgb(255, 255, 255), patch = rgb(120, 200, 255), skin = rgb(255, 170, 210), sparkle = rgb(255, 255, 255), rainbow = true },
	robot = { fur = rgb(164, 176, 196), belly = rgb(216, 226, 240), patch = rgb(92, 106, 134), skin = rgb(255, 150, 60), eye = rgb(60, 230, 255), metal = true },
	galaxy = { fur = rgb(74, 52, 142), belly = rgb(176, 146, 255), patch = rgb(42, 28, 92), skin = rgb(255, 120, 220), sparkle = rgb(190, 220, 255), stars = true },
}

-- { név, méret, hely, szín, mozgás, kicsiben is kell-e }
local PIECES = {
	{ "Body", v(0.9, 0.8, 0.84), v(0, 0.41, 0.02), "fur", nil, true },
	{ "Head", v(0.76, 0.58, 0.64), v(0, 0.7, -0.07), "fur", nil, true },
	{ "Belly", v(0.64, 0.62, 0.4), v(0, 0.36, -0.25), "belly", nil, true },
	{ "Patch", v(0.3, 0.36, 0.5), v(0, 0.86, 0), "patch" },
	{ "BackPatch", v(0.6, 0.5, 0.3), v(0, 0.5, 0.33), "patch" },
	{ "EarL", v(0.22, 0.24, 0.09), v(-0.27, 0.95, 0), "fur", nil, true },
	{ "EarR", v(0.22, 0.24, 0.09), v(0.27, 0.95, 0), "fur", nil, true },
	{ "InnerL", v(0.14, 0.15, 0.06), v(-0.27, 0.94, -0.035), "skin" },
	{ "InnerR", v(0.14, 0.15, 0.06), v(0.27, 0.94, -0.035), "skin" },
	{ "CheekL", v(0.32, 0.28, 0.28), v(-0.19, 0.6, -0.26), "belly", "cheek" },
	{ "CheekR", v(0.32, 0.28, 0.28), v(0.19, 0.6, -0.26), "belly", "cheek" },
	{ "Muzzle", v(0.24, 0.17, 0.16), v(0, 0.655, -0.345), "belly" },
	{ "Nose", v(0.08, 0.055, 0.05), v(0, 0.7, -0.425), "skin", nil, true },
	{ "Mouth", v(0.15, 0.16, 0.08), v(0, 0.565, -0.375), "mouth", "mouth" },
	{ "Tongue", v(0.1, 0.07, 0.08), v(0, 0.535, -0.39), "tongue", "mouth" },
	{ "ToothL", v(0.035, 0.055, 0.02), v(-0.02, 0.605, -0.415), "white" },
	{ "ToothR", v(0.035, 0.055, 0.02), v(0.02, 0.605, -0.415), "white" },
	{ "EyeL", v(0.11, 0.14, 0.07), v(-0.185, 0.77, -0.325), "eye", "eye", true },
	{ "EyeR", v(0.11, 0.14, 0.07), v(0.185, 0.77, -0.325), "eye", "eye", true },
	{ "GlintL", v(0.04, 0.045, 0.02), v(-0.165, 0.8, -0.357), "white", "eye" },
	{ "GlintR", v(0.04, 0.045, 0.02), v(0.205, 0.8, -0.357), "white", "eye" },
	{ "BlushL", v(0.11, 0.07, 0.05), v(-0.29, 0.655, -0.33), "blush", "cheek" },
	{ "BlushR", v(0.11, 0.07, 0.05), v(0.29, 0.655, -0.33), "blush", "cheek" },
	{ "ArmL", v(0.15, 0.22, 0.2), v(-0.3, 0.44, -0.33), "fur", "arm" },
	{ "ArmR", v(0.15, 0.22, 0.2), v(0.3, 0.44, -0.33), "fur", "arm" },
	{ "PawL", v(0.1, 0.09, 0.1), v(-0.25, 0.42, -0.43), "skin", "arm" },
	{ "PawR", v(0.1, 0.09, 0.1), v(0.25, 0.42, -0.43), "skin", "arm" },
	{ "FootL", v(0.2, 0.11, 0.3), v(-0.21, 0.055, -0.33), "skin", nil, true },
	{ "FootR", v(0.2, 0.11, 0.3), v(0.21, 0.055, -0.33), "skin", nil, true },
	{ "Tail", v(0.12, 0.12, 0.14), v(0, 0.2, 0.44), "skin" },
}

function Rig.new(species: string, parent: Instance, mini: boolean?)
	local palette = Rig.Palettes[species] or Rig.Palettes.classic
	local model = Instance.new("Model")
	model.Name = if mini then "Helper" else "Hamster"
	local rig = { model = model, palette = palette, pieces = {} }
	local colors = { fur = palette.fur, belly = palette.belly, patch = palette.patch, skin = palette.skin, eye = palette.eye or BLACK, white = WHITE, mouth = rgb(120, 40, 60), tongue = rgb(255, 128, 146), blush = palette.skin:Lerp(palette.belly, 0.35) }
	local function add(name, size, offset, color, move, material)
		local part = Shapes.egg(model, name, size, offset, color, material)
		part.CastShadow = name == "Body" or name == "Head"
		table.insert(rig.pieces, { part = part, size = size, at = offset, move = move, side = if offset.X < 0 then -1 else 1, name = name })
		return part
	end
	for _, piece in PIECES do
		if piece[6] or not mini then
			local key = piece[4]
			local material = if palette.metal and (key == "fur" or key == "patch") then Enum.Material.Metal elseif palette.eye and key == "eye" then Enum.Material.Neon else nil
			add(piece[1], piece[2], piece[3], colors[key], piece[5], material)
		end
	end
	if not mini and palette.metal then
		add("Antenna", v(0.025, 0.24, 0.025), v(0, 1.06, 0), palette.patch)
		add("Bulb", v(0.08, 0.08, 0.08), v(0, 1.18, 0), rgb(255, 90, 90), nil, Enum.Material.Neon)
	end
	if not mini and palette.stars then
		for index = 1, 14 do
			local angle, rise = index * 2.4, 0.2 + index * 0.045
			local wide = math.sqrt(math.max(0.02, 1 - ((rise - 0.41) / 0.4) ^ 2))
			add("Star", v(0.045, 0.045, 0.045), v(math.sin(angle) * 0.44 * wide, rise, 0.02 + math.abs(math.cos(angle)) * 0.41 * wide), rgb(220, 240, 255), nil, Enum.Material.Neon)
		end
	end
	model.Parent = parent
	return rig
end

-- pose: { wide, tall, mouth, eyes, cheeks, wave } - nyújtás, szájnyitás (0-1), szemnyitás (0-1), pofazacskó, karlengés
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
		elseif move == "cheek" then
			size = size * (1 + 0.35 * pose.cheeks)
			at = v(at.X * (1 + 0.15 * pose.cheeks), at.Y, at.Z)
		elseif move == "arm" then
			at = v(at.X, at.Y + pose.wave * (if piece.side < 0 then 1 else -1) * 0.05 + math.abs(pose.wave) * 0.03, at.Z)
		end
		piece.part.Size = v(size.X * wide, size.Y * tall, size.Z * wide) * height
		piece.part.CFrame = base * CFrame.new(at.X * wide * height, at.Y * tall * height, at.Z * wide * height)
	end
end

function Rig.tint(rig, color: Color3)
	for _, piece in rig.pieces do
		if piece.name == "Body" or piece.name == "Head" or piece.name == "EarL" or piece.name == "EarR" or piece.name == "ArmL" or piece.name == "ArmR" then
			piece.part.Color = color
		end
	end
end

return Rig
