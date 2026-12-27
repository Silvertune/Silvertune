--!nonstrict
-- Az ételek kinézete. Ugyanebből készül a földön heverő, a háton cipelt és a szájba repülő étel.

local Shapes = require(script.Parent:WaitForChild("Shapes"))

local FoodLook = {}

local rgb = Color3.fromRGB
local cf = CFrame.new
local turn = CFrame.Angles
local UP = turn(0, 0, math.rad(90)) -- álló henger
local FACE = turn(0, math.rad(90), 0) -- felénk néző korong

-- { fajta, méret, hely, szín, anyag }; az étel kb. 2 stud magas, a közepe a (0, 0, 0)
local PIECES = {
	seed = {
		{ "egg", Vector3.new(1.15, 1.9, 0.7), cf(0, 0, 0), rgb(255, 236, 188) },
		{ "egg", Vector3.new(0.3, 1.6, 0.76), cf(-0.22, 0, 0), rgb(110, 78, 66) },
		{ "egg", Vector3.new(0.3, 1.6, 0.76), cf(0.22, 0, 0), rgb(110, 78, 66) },
	},
	carrot = {
		{ "egg", Vector3.new(1, 1.5, 1), cf(0, 0.25, 0), rgb(255, 136, 44) },
		{ "egg", Vector3.new(0.6, 1.7, 0.6), cf(0, -0.35, 0), rgb(255, 136, 44) },
		{ "egg", Vector3.new(1.03, 0.12, 1.03), cf(0, 0.25, 0), rgb(232, 104, 24) },
		{ "egg", Vector3.new(0.72, 0.1, 0.72), cf(0, -0.3, 0), rgb(232, 104, 24) },
		{ "egg", Vector3.new(0.35, 1.1, 0.35), cf(-0.25, 1.2, 0) * turn(0, 0, 0.4), rgb(92, 194, 84) },
		{ "egg", Vector3.new(0.35, 1.1, 0.35), cf(0.25, 1.2, 0) * turn(0, 0, -0.4), rgb(112, 214, 96) },
	},
	cheese = {
		{ "wedge", Vector3.new(1.1, 1.5, 2), cf(0, 0, 0) * turn(0, math.rad(90), 0), rgb(255, 208, 64) },
		{ "egg", Vector3.new(0.5, 0.5, 0.2), cf(0.5, -0.3, -0.52), rgb(232, 168, 36) },
		{ "egg", Vector3.new(0.36, 0.36, 0.2), cf(0, -0.4, -0.52), rgb(232, 168, 36) },
		{ "egg", Vector3.new(0.5, 0.5, 0.2), cf(0.4, -0.2, 0.52), rgb(232, 168, 36) },
	},
	pizza = {
		{ "wedge", Vector3.new(0.3, 2, 0.95), cf(-0.475, -0.1, 0) * turn(math.rad(180), math.rad(90), 0), rgb(255, 206, 88) },
		{ "wedge", Vector3.new(0.3, 2, 0.95), cf(0.475, -0.1, 0) * turn(math.rad(180), math.rad(-90), 0), rgb(255, 206, 88) },
		{ "rod", Vector3.new(2.1, 0.45, 0.45), cf(0, 0.95, 0), rgb(214, 142, 66) },
		{ "rod", Vector3.new(0.4, 0.5, 0.5), cf(-0.35, 0.4, 0) * FACE, rgb(226, 74, 58) },
		{ "rod", Vector3.new(0.4, 0.5, 0.5), cf(0.35, 0.3, 0) * FACE, rgb(226, 74, 58) },
		{ "rod", Vector3.new(0.4, 0.42, 0.42), cf(0, -0.3, 0) * FACE, rgb(226, 74, 58) },
	},
	donut = {
		{ "egg", Vector3.new(2.1, 2.1, 1), cf(0, 0, 0), rgb(240, 180, 104) },
		{ "egg", Vector3.new(1.9, 1.9, 1.26), cf(0, 0.02, 0), rgb(255, 122, 180) },
		{ "rod", Vector3.new(1.3, 0.62, 0.62), cf(0, 0, 0) * FACE, rgb(150, 92, 52) },
		{ "box", Vector3.new(0.34, 0.12, 1.12), cf(0.55, 0.35, 0) * turn(0, 0, 0.6), rgb(255, 236, 110) },
		{ "box", Vector3.new(0.34, 0.12, 1.12), cf(-0.5, 0.4, 0) * turn(0, 0, -0.7), rgb(120, 220, 255) },
		{ "box", Vector3.new(0.34, 0.12, 1.12), cf(-0.35, -0.55, 0) * turn(0, 0, 0.5), rgb(255, 255, 255) },
		{ "box", Vector3.new(0.34, 0.12, 1.12), cf(0.5, -0.4, 0) * turn(0, 0, -0.5), rgb(150, 240, 140) },
	},
	nut = {
		{ "egg", Vector3.new(1.7, 2, 1.7), cf(0, -0.1, 0), rgb(255, 214, 64), Enum.Material.Neon },
		{ "egg", Vector3.new(1.9, 0.9, 1.9), cf(0, 0.6, 0), rgb(214, 142, 40) },
		{ "rod", Vector3.new(0.6, 0.3, 0.3), cf(0, 1.2, 0) * UP, rgb(214, 142, 40) },
	},
}

-- Felépíti az ételt a megadott helyen. Visszaadja a modellt és a darabjait (a mozgatáshoz).
function FoodLook.build(kind: string, frame: CFrame, scale: number, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Food"
	local pieces = {}
	for index, piece in PIECES[kind] do
		local offset = CFrame.new(piece[3].Position * scale) * (piece[3] - piece[3].Position)
		local size, place = piece[2] * scale, frame * offset
		local part
		if piece[1] == "egg" then
			part = Shapes.egg(model, "Piece", size, place.Position, piece[4], piece[5])
			part.CFrame = place
		elseif piece[1] == "wedge" then
			part = Shapes.wedge(model, "Piece", size, place, piece[4], piece[5])
		else
			part = Shapes.tilted(model, "Piece", size, place, piece[4], piece[5])
			if piece[1] == "rod" then
				part.Shape = Enum.PartType.Cylinder
			end
		end
		part.CastShadow = index == 1
		pieces[index] = { part = part, offset = offset }
	end
	model.Parent = parent
	return { model = model, pieces = pieces }
end

function FoodLook.move(food, frame: CFrame)
	for _, piece in food.pieces do
		piece.part.CFrame = frame * piece.offset
	end
end

return FoodLook
