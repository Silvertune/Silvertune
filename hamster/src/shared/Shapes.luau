--!nonstrict
-- Építőelemek: dobozok, hengerek, gömbölyű formák (a Wrongwick játékból átvéve).
-- A "hull" a láthatatlan ütköződoboz: ez adja a tárgy fizikai alakját, a látványt
-- a rárakott díszek (nem ütköznek).

local Shapes = {}

local PLASTIC = Enum.Material.SmoothPlastic
local TINY = 0.6 -- ennél kisebb dísz nem vet árnyékot (gyorsabb így)

local function make(className: string, parent: Instance, name: string, size: Vector3, frame: CFrame, color: Color3, material: Enum.Material?, solid: boolean)
	local part = Instance.new(className)
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Material = material or PLASTIC
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if not solid then
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = math.max(size.X, size.Y, size.Z) > TINY and math.min(size.X, size.Y, size.Z) > 0.1
	end
	part.Parent = parent
	return part
end

-- Tömör doboz, aminek neki lehet menni.
function Shapes.box(parent, name, size, position, color, material): Part
	return make("Part", parent, name, size, CFrame.new(position), color, material, true)
end

-- Dísz: doboz, amin át lehet menni.
function Shapes.deco(parent, name, size, position, color, material): Part
	return make("Part", parent, name, size, CFrame.new(position), color, material, false)
end

-- Elforgatott dísz.
function Shapes.tilted(parent, name, size, frame, color, material): Part
	return make("Part", parent, name, size, frame, color, material, false)
end

-- Láthatatlan ütköződoboz.
function Shapes.hull(parent, name, size, position): Part
	local part = make("Part", parent, name, size, CFrame.new(position), Color3.fromRGB(255, 255, 255), nil, true)
	part.Transparency = 1
	part.CastShadow = false
	return part
end

-- A henger a saját X tengelye mentén fekszik; ezekkel a forgatásokkal áll a kívánt irányba.
local AXES = {
	x = CFrame.new(0, 0, 0),
	y = CFrame.Angles(0, 0, math.rad(90)),
	z = CFrame.Angles(0, math.rad(90), 0),
}

-- Henger a megadott tengely ("x", "y" = álló, "z") mentén.
function Shapes.rod(parent, name, axis: string, length: number, diameter: number, position, color, material): Part
	local part = make("Part", parent, name, Vector3.new(length, diameter, diameter), CFrame.new(position) * AXES[axis], color, material, false)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- Tojásforma: bármilyen arányban nyújtható gömb.
function Shapes.egg(parent, name, size, position, color, material): Part
	local part = make("Part", parent, name, size, CFrame.new(position), color, material, false)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Elforgatott tömör doboz; "hidden" esetén láthatatlan fal.
function Shapes.block(parent, name, size, frame, color, material, hidden: boolean?): Part
	local part = make("Part", parent, name, size, frame, color, material, true)
	if hidden then
		part.Transparency = 1
		part.CastShadow = false
	end
	return part
end

-- Ék (tető): a lejtő a saját -Z oldala felé ereszkedik.
function Shapes.wedge(parent, name, size, frame, color, material)
	return make("WedgePart", parent, name, size, frame, color, material, false)
end

return Shapes
